<?php

namespace App\Http\Controllers\Inventory;

use App\Http\Controllers\Controller;
use App\Models\Household;
use App\Models\HouseholdMember;
use App\Models\InventoryItem;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class InventoryItemController extends Controller
{
    public function index(Request $request, Household $household): JsonResponse
    {
        $this->assertMember($request->user(), $household);

        $query = InventoryItem::where('household_id', $household->id);

        if ($search = $request->query('search')) {
            $query->where('name', 'like', "%{$search}%");
        }

        $items = $query->orderBy('name')->get();

        return response()->json(['items' => $items]);
    }

    public function store(Request $request, Household $household): JsonResponse
    {
        $member = $this->assertMember($request->user(), $household);
        abort_if($member->role === 'viewer', 403, 'Viewer tidak boleh tambah barangan.');

        $validated = $request->validate([
            'name' => ['required', 'string', 'max:150'],
            'quantity' => ['sometimes', 'integer', 'min:0'],
            'category' => ['nullable', 'string', 'max:50'],
            'location' => ['nullable', 'string', 'max:100'],
            'purchased_at' => ['nullable', 'date'],
            'warranty_until' => ['nullable', 'date'],
            'expires_at' => ['nullable', 'date'],
        ]);

        $item = InventoryItem::create($validated + [
            'household_id' => $household->id,
            'created_by' => $request->user()->id,
        ]);

        return response()->json(['item' => $item], 201);
    }

    public function update(Request $request, Household $household, InventoryItem $item): JsonResponse
    {
        $member = $this->assertMember($request->user(), $household);
        abort_unless($item->household_id === $household->id, 404);
        abort_if($member->role === 'viewer', 403, 'Viewer tidak boleh ubah barangan.');

        $validated = $request->validate([
            'name' => ['sometimes', 'string', 'max:150'],
            'quantity' => ['sometimes', 'integer', 'min:0'],
            'category' => ['sometimes', 'nullable', 'string', 'max:50'],
            'location' => ['sometimes', 'nullable', 'string', 'max:100'],
            'purchased_at' => ['sometimes', 'nullable', 'date'],
            'warranty_until' => ['sometimes', 'nullable', 'date'],
            'expires_at' => ['sometimes', 'nullable', 'date'],
        ]);

        $item->update($validated);

        return response()->json(['item' => $item]);
    }

    public function destroy(Request $request, Household $household, InventoryItem $item): JsonResponse
    {
        $member = $this->assertMember($request->user(), $household);
        abort_unless($item->household_id === $household->id, 404);
        abort_if($member->role === 'viewer', 403, 'Viewer tidak boleh padam barangan.');

        $item->delete();

        return response()->json(['message' => 'Barangan dipadam.']);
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
