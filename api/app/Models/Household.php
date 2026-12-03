<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Household extends Model
{
    protected $fillable = ['name', 'created_by', 'currency', 'timezone'];

    public function members(): HasMany
    {
        return $this->hasMany(HouseholdMember::class);
    }

    public function activeMembers(): HasMany
    {
        return $this->members()->where('status', 'active');
    }

    public function creator(): BelongsTo
    {
        return $this->belongsTo(User::class, 'created_by');
    }

    public function subscriptions(): HasMany
    {
        return $this->hasMany(HouseholdSubscription::class);
    }

    public function activeSubscription(): BelongsTo
    {
        // dipanggil melalui householdSubscriptions aktif terkini
        return $this->belongsTo(HouseholdSubscription::class, 'id', 'household_id');
    }
}
