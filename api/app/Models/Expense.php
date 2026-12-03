<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Expense extends Model
{
    protected $fillable = [
        'household_id', 'title', 'type', 'category',
        'amount_sen', 'spent_at', 'due_date', 'status', 'created_by',
    ];

    protected $casts = [
        'spent_at' => 'date',
        'due_date' => 'date',
    ];
}
