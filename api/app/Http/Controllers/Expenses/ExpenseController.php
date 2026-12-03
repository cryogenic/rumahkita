<?php

namespace App\Http\Controllers\Expenses;

use App\Http\Controllers\Controller;
use App\Models\Budget;
use App\Models\Expense;
use App\Models\Household;
use App\Models\HouseholdMember;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ExpenseController extends Controller
{
    public function index(Request $request, Household $household): JsonResponse
    {
        $this->assertMember($request->user(), $household);

        $month = (int) $request->query('month', now()->month);
        $year = (int) $request->query('year', now()->year);

        $expenses = Expense::where('household_id', $household->id)
            ->whereYear('spent_at', $year)
            ->whereMonth('spent_at', $month)
            ->orderBy('spent_at', 'desc')
            ->get();

        $totalPaidSen = $expenses->where('status', 'paid')->sum('amount_sen');
        $totalUnpaidBillsSen = $expenses->where('type', 'bill')->where('status', 'unpaid')->sum('amount_sen');

        $byCategory = $expenses->groupBy('category')->map->sum('amount_sen');

        return response()->json([
            'expenses' => $expenses,
            'summary' => [
                'month' => $month,
                'year' => $year,
                'total_paid_sen' => $totalPaidSen,
                'total_unpaid_bills_sen' => $totalUnpaidBillsSen,
                'by_category_sen' => $byCategory,
            ],
        ]);
    }

    public function store(Request $request, Household $household): JsonResponse
    {
        $member = $this->assertMember($request->user(), $household);
        abort_if($member->role === 'viewer', 403, 'Viewer tidak boleh cipta rekod.');

        $validated = $request->validate([
            'title' => ['required', 'string', 'max:150'],
            'type' => ['required', 'in:bill,expense'],
            'category' => ['nullable', 'string', 'max:50'],
            'amount_sen' => ['required', 'integer', 'min:0'],
            'spent_at' => ['required', 'date'],
            'due_date' => ['nullable', 'date', 'required_if:type,bill'],
            'status' => ['sometimes', 'in:paid,unpaid'],
        ]);

        $expense = Expense::create($validated + [
            'household_id' => $household->id,
            'created_by' => $request->user()->id,
        ]);

        return response()->json(['expense' => $expense], 201);
    }

    public function update(Request $request, Household $household, Expense $expense): JsonResponse
    {
        $member = $this->assertMember($request->user(), $household);
        abort_unless($expense->household_id === $household->id, 404);
        abort_if($member->role === 'viewer', 403, 'Viewer tidak boleh ubah rekod.');

        $validated = $request->validate([
            'title' => ['sometimes', 'string', 'max:150'],
            'category' => ['sometimes', 'nullable', 'string', 'max:50'],
            'amount_sen' => ['sometimes', 'integer', 'min:0'],
            'spent_at' => ['sometimes', 'date'],
            'due_date' => ['sometimes', 'nullable', 'date'],
            'status' => ['sometimes', 'in:paid,unpaid'],
        ]);

        $expense->update($validated);

        return response()->json(['expense' => $expense]);
    }

    public function destroy(Request $request, Household $household, Expense $expense): JsonResponse
    {
        $member = $this->assertMember($request->user(), $household);
        abort_unless($expense->household_id === $household->id, 404);
        abort_if($member->role === 'viewer', 403, 'Viewer tidak boleh padam rekod.');

        $expense->delete();

        return response()->json(['message' => 'Rekod dipadam.']);
    }

    public function setBudget(Request $request, Household $household): JsonResponse
    {
        $member = $this->assertMember($request->user(), $household);
        abort_if(! in_array($member->role, ['owner', 'admin']), 403, 'Hanya Owner/Admin boleh tetap bajet.');

        $validated = $request->validate([
            'month' => ['required', 'integer', 'between:1,12'],
            'year' => ['required', 'integer'],
            'amount_sen' => ['required', 'integer', 'min:0'],
            'category' => ['nullable', 'string', 'max:50'],
        ]);

        $budget = Budget::updateOrCreate(
            [
                'household_id' => $household->id,
                'month' => $validated['month'],
                'year' => $validated['year'],
                'category' => $validated['category'] ?? null,
            ],
            ['amount_sen' => $validated['amount_sen']]
        );

        return response()->json(['budget' => $budget]);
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
