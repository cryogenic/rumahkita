<?php

namespace App\Http\Controllers\Shopping;

use App\Http\Controllers\Controller;
use App\Models\Household;
use App\Models\HouseholdMember;
use App\Models\ShoppingItem;
use App\Models\ShoppingList;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ShoppingController extends Controller
{
    public function index(Request $request, Household $household): JsonResponse
    {
        $this->assertMember($request->user(), $household);

        $list = ShoppingList::firstOrCreate(
            ['household_id' => $household->id],
            ['name' => 'Senarai Belian']
        );

        $items = $list->items()->with('purchasedBy')->orderBy('is_purchased')->orderBy('name')->get();

        return response()->json(['list' => $list, 'items' => $items]);
    }

    public function store(Request $request, Household $household): JsonResponse
    {
        $member = $this->assertMember($request->user(), $household);
        abort_if(in_array($member->role, ['viewer']), 403, 'Viewer tidak boleh tambah item.');

        $validated = $request->validate([
            'name' => ['required', 'string', 'max:100'],
            'quantity' => ['nullable', 'integer', 'min:1'],
            'category' => ['nullable', 'string', 'max:50'],
            'note' => ['nullable', 'string', 'max:255'],
        ]);

        $list = ShoppingList::firstOrCreate(
            ['household_id' => $household->id],
            ['name' => 'Senarai Belian']
        );

        $item = $list->items()->create($validated + [
            'household_id' => $household->id,
            'created_by' => $request->user()->id,
        ]);

        return response()->json(['item' => $item], 201);
    }

    public function update(Request $request, Household $household, ShoppingItem $item): JsonResponse
    {
        $member = $this->assertMember($request->user(), $household);
        abort_unless($item->household_id === $household->id, 404);
        abort_if(in_array($member->role, ['viewer']), 403, 'Viewer tidak boleh ubah item.');

        $validated = $request->validate([
            'name' => ['sometimes', 'string', 'max:100'],
            'quantity' => ['sometimes', 'integer', 'min:1'],
            'category' => ['sometimes', 'nullable', 'string', 'max:50'],
            'note' => ['sometimes', 'nullable', 'string', 'max:255'],
            'is_purchased' => ['sometimes', 'boolean'],
        ]);

        if (array_key_exists('is_purchased', $validated)) {
            $validated['purchased_at'] = $validated['is_purchased'] ? now() : null;
            $validated['purchased_by'] = $validated['is_purchased'] ? $request->user()->id : null;
        }

        $item->update($validated);

        return response()->json(['item' => $item->load('purchasedBy')]);
    }

    public function destroy(Request $request, Household $household, ShoppingItem $item): JsonResponse
    {
        $member = $this->assertMember($request->user(), $household);
        abort_unless($item->household_id === $household->id, 404);
        abort_if(in_array($member->role, ['viewer']), 403, 'Viewer tidak boleh padam item.');

        $item->delete();

        return response()->json(['message' => 'Item dipadam.']);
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
