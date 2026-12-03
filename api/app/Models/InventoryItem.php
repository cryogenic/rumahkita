<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class InventoryItem extends Model
{
    protected $fillable = [
        'household_id', 'name', 'quantity', 'category', 'location',
        'purchased_at', 'warranty_until', 'expires_at', 'created_by',
    ];

    protected $casts = [
        'purchased_at' => 'date',
        'warranty_until' => 'date',
        'expires_at' => 'date',
    ];
}
