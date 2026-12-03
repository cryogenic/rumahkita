<?php

namespace App\Http\Controllers\Household;

use App\Http\Controllers\Controller;
use App\Models\Household;
use App\Models\HouseholdInvitation;
use App\Models\HouseholdMember;
use App\Models\SubscriptionPlan;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;

class HouseholdController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $households = Household::whereHas('members', function ($q) use ($request) {
            $q->where('user_id', $request->user()->id)->where('status', 'active');
        })->with('activeMembers.user')->get();

        return response()->json(['households' => $households]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'name' => ['required', 'string', 'max:100'],
        ]);

        $household = DB::transaction(function () use ($request, $validated) {
            $household = Household::create([
                'name' => $validated['name'],
                'created_by' => $request->user()->id,
            ]);

            HouseholdMember::create([
                'household_id' => $household->id,
                'user_id' => $request->user()->id,
                'role' => 'owner',
                'status' => 'active',
                'joined_at' => now(),
            ]);

            $freePlan = SubscriptionPlan::where('code', 'free')->first();
            if ($freePlan) {
                $household->subscriptions()->create([
                    'plan_id' => $freePlan->id,
                    'status' => 'active',
                    'starts_at' => now(),
                ]);
            }

            return $household;
        });

        return response()->json(['household' => $household->load('activeMembers.user')], 201);
    }

    public function show(Request $request, Household $household): JsonResponse
    {
        $this->assertMember($request->user(), $household);

        return response()->json(['household' => $household->load('activeMembers.user')]);
    }

    public function update(Request $request, Household $household): JsonResponse
    {
        $member = $this->assertMember($request->user(), $household);
        $this->assertRole($member, ['owner', 'admin']);

        $validated = $request->validate([
            'name' => ['sometimes', 'string', 'max:100'],
        ]);

        $household->update($validated);

        return response()->json(['household' => $household]);
    }

    public function destroy(Request $request, Household $household): JsonResponse
    {
        $member = $this->assertMember($request->user(), $household);
        $this->assertRole($member, ['owner']);

        $household->delete();

        return response()->json(['message' => 'Household dipadam.']);
    }

    public function members(Request $request, Household $household): JsonResponse
    {
        $this->assertMember($request->user(), $household);

        return response()->json(['members' => $household->activeMembers()->with('user')->get()]);
    }

    public function updateMember(Request $request, Household $household, HouseholdMember $member): JsonResponse
    {
        $actor = $this->assertMember($request->user(), $household);
        $this->assertRole($actor, ['owner', 'admin']);

        if ($member->role === 'owner') {
            return response()->json(['message' => 'Owner tidak boleh diubah oleh Admin.'], 403);
        }

        $validated = $request->validate([
            'role' => ['sometimes', 'string', 'in:admin,adult_member,member,viewer'],
            'status' => ['sometimes', 'string', 'in:active,removed'],
        ]);

        if (isset($validated['status']) && $validated['status'] === 'removed') {
            if ($validated['status'] === 'removed' && $actor->role !== 'owner') {
                return response()->json(['message' => 'Hanya Owner boleh buang ahli.'], 403);
            }
        }

        $member->update($validated);

        return response()->json(['member' => $member->load('user')]);
    }

    public function invite(Request $request, Household $household): JsonResponse
    {
        $actor = $this->assertMember($request->user(), $household);
        $this->assertRole($actor, ['owner', 'admin']);

        $validated = $request->validate([
            'email' => ['nullable', 'email'],
            'role' => ['sometimes', 'string', 'in:admin,adult_member,member,viewer'],
        ]);

        // Semakan had ahli dalam transaksi DB (elak race condition dua jemputan serentak)
        $invitation = DB::transaction(function () use ($household, $request, $validated) {
            $activeCount = $household->activeMembers()->lockForUpdate()->count();

            $max = $this->maxActiveMembers($household);

            if ($activeCount >= $max) {
                abort(422, "Had ahli aktif ($max) telah dicapai. Naik taraf ke Premium untuk tambah ahli.");
            }

            $token = Str::random(40);

            return HouseholdInvitation::create([
                'household_id' => $household->id,
                'invited_by' => $request->user()->id,
                'token_hash' => hash('sha256', $token),
                'role' => $validated['role'] ?? 'member',
                'email' => $validated['email'] ?? null,
                'status' => 'pending',
                'expires_at' => now()->addDays(7),
            ])->only(['id', 'household_id', 'role', 'email', 'status', 'expires_at']) + ['token' => $token];
        });

        return response()->json(['invitation' => $invitation], 201);
    }

    public function acceptInvitation(Request $request, string $token): JsonResponse
    {
        $invitation = HouseholdInvitation::where('token_hash', hash('sha256', $token))
            ->where('status', 'pending')
            ->first();

        if (! $invitation || $invitation->expires_at->isPast()) {
            return response()->json(['message' => 'Jemputan tidak sah atau telah luput.'], 422);
        }

        $household = $invitation->household;

        $member = DB::transaction(function () use ($request, $invitation, $household) {
            $activeCount = $household->activeMembers()->lockForUpdate()->count();
            $max = $this->maxActiveMembers($household);

            if ($activeCount >= $max) {
                abort(422, "Had ahli aktif ($max) telah dicapai.");
            }

            $invitation->update(['status' => 'accepted', 'accepted_at' => now()]);

            return HouseholdMember::updateOrCreate(
                ['household_id' => $household->id, 'user_id' => $request->user()->id],
                [
                    'role' => $invitation->role,
                    'status' => 'active',
                    'joined_at' => now(),
                ]
            );
        });

        return response()->json(['member' => $member, 'household' => $household]);
    }

    private function maxActiveMembers(Household $household): int
    {
        $active = $household->subscriptions()->where('status', 'active')->latest()->first();
        $plan = $active?->plan;

        return $plan?->max_active_members ?? 5;
    }

    private function assertMember($user, Household $household): HouseholdMember
    {
        $member = HouseholdMember::where('household_id', $household->id)
            ->where('user_id', $user->id)
            ->where('status', 'active')
            ->first();

        abort_unless($member, 403, 'Anda bukan ahli household ini.');

        return $member;
    }

    private function assertRole(HouseholdMember $member, array $roles): void
    {
        abort_unless(in_array($member->role, $roles), 403, 'Peranan anda tidak dibenarkan.');
    }
}
