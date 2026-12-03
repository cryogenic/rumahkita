<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class HouseholdMember extends Model
{
    protected $fillable = ['household_id', 'user_id', 'role', 'status', 'nickname', 'joined_at'];

    public const ROLES = ['owner', 'admin', 'adult_member', 'member', 'viewer'];

    public function household(): BelongsTo
    {
        return $this->belongsTo(Household::class);
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
