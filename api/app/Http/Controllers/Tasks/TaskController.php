<?php

namespace App\Http\Controllers\Tasks;

use App\Http\Controllers\Controller;
use App\Models\Household;
use App\Models\HouseholdMember;
use App\Models\Task;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class TaskController extends Controller
{
    public function index(Request $request, Household $household): JsonResponse
    {
        $this->assertMember($request->user(), $household);

        $tasks = Task::where('household_id', $household->id)
            ->with('assignee')
            ->orderBy('status')
            ->orderBy('due_date')
            ->get();

        return response()->json(['tasks' => $tasks]);
    }

    public function store(Request $request, Household $household): JsonResponse
    {
        $member = $this->assertMember($request->user(), $household);
        abort_if($member->role === 'viewer', 403, 'Viewer tidak boleh cipta tugasan.');

        $validated = $request->validate([
            'title' => ['required', 'string', 'max:150'],
            'description' => ['nullable', 'string'],
            'assigned_to' => ['nullable', 'exists:users,id'],
            'due_date' => ['nullable', 'date'],
            'priority' => ['sometimes', 'in:low,medium,high'],
            'repeat_rule' => ['sometimes', 'in:none,weekly,monthly'],
        ]);

        $task = Task::create($validated + [
            'household_id' => $household->id,
            'created_by' => $request->user()->id,
        ]);

        return response()->json(['task' => $task->load('assignee')], 201);
    }

    public function update(Request $request, Household $household, Task $task): JsonResponse
    {
        $member = $this->assertMember($request->user(), $household);
        abort_unless($task->household_id === $household->id, 404);
        abort_if($member->role === 'viewer', 403, 'Viewer tidak boleh ubah tugasan.');

        $validated = $request->validate([
            'title' => ['sometimes', 'string', 'max:150'],
            'description' => ['sometimes', 'nullable', 'string'],
            'assigned_to' => ['sometimes', 'nullable', 'exists:users,id'],
            'due_date' => ['sometimes', 'nullable', 'date'],
            'priority' => ['sometimes', 'in:low,medium,high'],
            'repeat_rule' => ['sometimes', 'in:none,weekly,monthly'],
            'status' => ['sometimes', 'in:pending,done'],
        ]);

        if (($validated['status'] ?? null) === 'done') {
            $validated['completed_at'] = now();
            // Tugasan berulang: apabila siap, jana ulangan seterusnya
            if ($task->repeat_rule !== 'none') {
                $nextDue = $task->due_date?->copy()->addDays(
                    $task->repeat_rule === 'weekly' ? 7 : 30
                );
                Task::create($task->only([
                    'household_id', 'title', 'description', 'assigned_to',
                    'priority', 'repeat_rule', 'created_by',
                ]) + ['due_date' => $nextDue, 'status' => 'pending']);
            }
        } elseif (array_key_exists('status', $validated)) {
            $validated['completed_at'] = null;
        }

        $task->update($validated);

        return response()->json(['task' => $task->load('assignee')]);
    }

    public function destroy(Request $request, Household $household, Task $task): JsonResponse
    {
        $member = $this->assertMember($request->user(), $household);
        abort_unless($task->household_id === $household->id, 404);
        abort_if($member->role === 'viewer', 403, 'Viewer tidak boleh padam tugasan.');

        $task->delete();

        return response()->json(['message' => 'Tugasan dipadam.']);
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
