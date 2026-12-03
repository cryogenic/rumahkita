<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Note extends Model
{
    protected $fillable = [
        'household_id', 'title', 'body', 'category', 'is_pinned', 'visibility', 'created_by',
    ];

    protected $casts = [
        'is_pinned' => 'boolean',
    ];
}
