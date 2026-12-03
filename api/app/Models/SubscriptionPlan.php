<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class SubscriptionPlan extends Model
{
    protected $fillable = ['code', 'name', 'max_active_members', 'price_sen', 'interval', 'is_active'];

    public function subscriptions(): HasMany
    {
        return $this->hasMany(HouseholdSubscription::class, 'plan_id');
    }
}
