<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class ShoppingItem extends Model
{
    protected $fillable = [
        'shopping_list_id', 'household_id', 'name', 'quantity',
        'category', 'note', 'is_purchased', 'purchased_by', 'purchased_at', 'created_by',
    ];

    protected $casts = [
        'is_purchased' => 'boolean',
        'purchased_at' => 'datetime',
    ];

    public function purchasedBy(): BelongsTo
    {
        return $this->belongsTo(User::class, 'purchased_by');
    }
}
