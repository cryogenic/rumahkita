<?php

namespace Database\Seeders;

use App\Models\SubscriptionPlan;
use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        SubscriptionPlan::updateOrCreate(
            ['code' => 'free'],
            [
                'name' => 'Free',
                'max_active_members' => 5,
                'price_sen' => 0,
                'interval' => null,
                'is_active' => true,
            ]
        );

        SubscriptionPlan::updateOrCreate(
            ['code' => 'premium_monthly'],
            [
                'name' => 'Premium Bulanan',
                'max_active_members' => null,
                'price_sen' => 490,
                'interval' => 'month',
                'is_active' => true,
            ]
        );

        SubscriptionPlan::updateOrCreate(
            ['code' => 'premium_yearly'],
            [
                'name' => 'Premium Tahunan',
                'max_active_members' => null,
                'price_sen' => 3990,
                'interval' => 'year',
                'is_active' => true,
            ]
        );
    }
}
