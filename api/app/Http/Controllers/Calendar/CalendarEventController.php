<?php

namespace App\Http\Controllers\Calendar;

use App\Http\Controllers\Controller;
use App\Models\CalendarEvent;
use App\Models\Household;
use App\Models\HouseholdMember;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class CalendarEventController extends Controller
{
    public function index(Request $request, Household $household): JsonResponse
    {
        $this->assertMember($request->user(), $household);

        $events = CalendarEvent::where('household_id', $household->id)
            ->orderBy('starts_at')
            ->get();

        return response()->json(['events' => $events]);
    }

    public function store(Request $request, Household $household): JsonResponse
    {
        $member = $this->assertMember($request->user(), $household);
        abort_if($member->role === 'viewer', 403, 'Viewer tidak boleh cipta acara.');

        $validated = $request->validate([
            'title' => ['required', 'string', 'max:150'],
            'description' => ['nullable', 'string'],
            'location' => ['nullable', 'string', 'max:255'],
            'starts_at' => ['required', 'date'],
            'ends_at' => ['nullable', 'date', 'after_or_equal:starts_at'],
            'repeat_rule' => ['sometimes', 'in:none,weekly,monthly'],
            'reminder_at' => ['nullable', 'date'],
        ]);

        $event = CalendarEvent::create($validated + [
            'household_id' => $household->id,
            'created_by' => $request->user()->id,
        ]);

        return response()->json(['event' => $event], 201);
    }

    public function update(Request $request, Household $household, CalendarEvent $event): JsonResponse
    {
        $member = $this->assertMember($request->user(), $household);
        abort_unless($event->household_id === $household->id, 404);
        abort_if($member->role === 'viewer', 403, 'Viewer tidak boleh ubah acara.');

        $validated = $request->validate([
            'title' => ['sometimes', 'string', 'max:150'],
            'description' => ['sometimes', 'nullable', 'string'],
            'location' => ['sometimes', 'nullable', 'string', 'max:255'],
            'starts_at' => ['sometimes', 'date'],
            'ends_at' => ['sometimes', 'nullable', 'date', 'after_or_equal:starts_at'],
            'repeat_rule' => ['sometimes', 'in:none,weekly,monthly'],
            'reminder_at' => ['sometimes', 'nullable', 'date'],
        ]);

        $event->update($validated);

        return response()->json(['event' => $event]);
    }

    public function destroy(Request $request, Household $household, CalendarEvent $event): JsonResponse
    {
        $member = $this->assertMember($request->user(), $household);
        abort_unless($event->household_id === $household->id, 404);
        abort_if($member->role === 'viewer', 403, 'Viewer tidak boleh padam acara.');

        $event->delete();

        return response()->json(['message' => 'Acara dipadam.']);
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
