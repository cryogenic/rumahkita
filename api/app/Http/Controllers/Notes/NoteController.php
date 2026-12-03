<?php

namespace App\Http\Controllers\Notes;

use App\Http\Controllers\Controller;
use App\Models\Household;
use App\Models\HouseholdMember;
use App\Models\Note;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class NoteController extends Controller
{
    public function index(Request $request, Household $household): JsonResponse
    {
        $member = $this->assertMember($request->user(), $household);

        $query = Note::where('household_id', $household->id);

        // Keterlihatan asas: nota owner_admin hanya kelihatan Owner/Admin
        if (! in_array($member->role, ['owner', 'admin'])) {
            $query->where(function ($q) {
                $q->where('visibility', 'all')->orWhere('created_by', auth()->id());
            });
        }

        if ($search = $request->query('search')) {
            $query->where(function ($q) use ($search) {
                $q->where('title', 'like', "%{$search}%")->orWhere('body', 'like', "%{$search}%");
            });
        }

        $notes = $query->orderByDesc('is_pinned')->orderBy('title')->get();

        return response()->json(['notes' => $notes]);
    }

    public function store(Request $request, Household $household): JsonResponse
    {
        $member = $this->assertMember($request->user(), $household);
        abort_if($member->role === 'viewer', 403, 'Viewer tidak boleh cipta nota.');

        $validated = $request->validate([
            'title' => ['required', 'string', 'max:150'],
            'body' => ['nullable', 'string'],
            'category' => ['nullable', 'string', 'max:50'],
            'is_pinned' => ['sometimes', 'boolean'],
            'visibility' => ['sometimes', 'in:all,owner_admin'],
        ]);

        $note = Note::create($validated + [
            'household_id' => $household->id,
            'created_by' => $request->user()->id,
        ]);

        return response()->json(['note' => $note], 201);
    }

    public function update(Request $request, Household $household, Note $note): JsonResponse
    {
        $member = $this->assertMember($request->user(), $household);
        abort_unless($note->household_id === $household->id, 404);
        abort_if($member->role === 'viewer', 403, 'Viewer tidak boleh ubah nota.');

        $validated = $request->validate([
            'title' => ['sometimes', 'string', 'max:150'],
            'body' => ['sometimes', 'nullable', 'string'],
            'category' => ['sometimes', 'nullable', 'string', 'max:50'],
            'is_pinned' => ['sometimes', 'boolean'],
            'visibility' => ['sometimes', 'in:all,owner_admin'],
        ]);

        $note->update($validated);

        return response()->json(['note' => $note]);
    }

    public function destroy(Request $request, Household $household, Note $note): JsonResponse
    {
        $member = $this->assertMember($request->user(), $household);
        abort_unless($note->household_id === $household->id, 404);
        abort_if($member->role === 'viewer', 403, 'Viewer tidak boleh padam nota.');

        $note->delete();

        return response()->json(['message' => 'Nota dipadam.']);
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
}
