<?php

use App\Http\Controllers\Auth\AuthController;
use App\Http\Controllers\Household\HouseholdController;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->group(function () {
    Route::get('/health', function () {
        return response()->json([
            'status' => 'ok',
            'app' => 'RumahKita API',
            'version' => 'v1',
        ]);
    });

    // Auth (awam)
    Route::post('/auth/register', [AuthController::class, 'register']);
    Route::post('/auth/login', [AuthController::class, 'login']);

    Route::middleware('auth:sanctum')->group(function () {
        Route::post('/auth/logout', [AuthController::class, 'logout']);
        Route::get('/auth/me', [AuthController::class, 'me']);

        // Households
        Route::get('/households', [HouseholdController::class, 'index']);
        Route::post('/households', [HouseholdController::class, 'store']);
        Route::get('/households/{household}', [HouseholdController::class, 'show']);
        Route::patch('/households/{household}', [HouseholdController::class, 'update']);
        Route::delete('/households/{household}', [HouseholdController::class, 'destroy']);
        Route::get('/households/{household}/members', [HouseholdController::class, 'members']);
        Route::patch('/households/{household}/members/{member}', [HouseholdController::class, 'updateMember']);
        Route::post('/households/{household}/invitations', [HouseholdController::class, 'invite']);
        Route::post('/invitations/{token}/accept', [HouseholdController::class, 'acceptInvitation']);
    });
});
