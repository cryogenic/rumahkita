<?php

use App\Http\Controllers\Auth\AuthController;
use App\Http\Controllers\Calendar\CalendarEventController;
use App\Http\Controllers\Expenses\ExpenseController;
use App\Http\Controllers\Household\HouseholdController;
use App\Http\Controllers\Inventory\InventoryItemController;
use App\Http\Controllers\Notes\NoteController;
use App\Http\Controllers\Shopping\ShoppingController;
use App\Http\Controllers\Tasks\TaskController;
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

        // Shopping
        Route::get('/households/{household}/shopping', [ShoppingController::class, 'index']);
        Route::post('/households/{household}/shopping', [ShoppingController::class, 'store']);
        Route::patch('/households/{household}/shopping/{item}', [ShoppingController::class, 'update']);
        Route::delete('/households/{household}/shopping/{item}', [ShoppingController::class, 'destroy']);

        // Tasks
        Route::get('/households/{household}/tasks', [TaskController::class, 'index']);
        Route::post('/households/{household}/tasks', [TaskController::class, 'store']);
        Route::patch('/households/{household}/tasks/{task}', [TaskController::class, 'update']);
        Route::delete('/households/{household}/tasks/{task}', [TaskController::class, 'destroy']);

        // Calendar
        Route::get('/households/{household}/events', [CalendarEventController::class, 'index']);
        Route::post('/households/{household}/events', [CalendarEventController::class, 'store']);
        Route::patch('/households/{household}/events/{event}', [CalendarEventController::class, 'update']);
        Route::delete('/households/{household}/events/{event}', [CalendarEventController::class, 'destroy']);

        // Expenses & budgets
        Route::get('/households/{household}/expenses', [ExpenseController::class, 'index']);
        Route::post('/households/{household}/expenses', [ExpenseController::class, 'store']);
        Route::patch('/households/{household}/expenses/{expense}', [ExpenseController::class, 'update']);
        Route::delete('/households/{household}/expenses/{expense}', [ExpenseController::class, 'destroy']);
        Route::post('/households/{household}/budgets', [ExpenseController::class, 'setBudget']);

        // Inventory
        Route::get('/households/{household}/inventory', [InventoryItemController::class, 'index']);
        Route::post('/households/{household}/inventory', [InventoryItemController::class, 'store']);
        Route::patch('/households/{household}/inventory/{item}', [InventoryItemController::class, 'update']);
        Route::delete('/households/{household}/inventory/{item}', [InventoryItemController::class, 'destroy']);

        // Notes
        Route::get('/households/{household}/notes', [NoteController::class, 'index']);
        Route::post('/households/{household}/notes', [NoteController::class, 'store']);
        Route::patch('/households/{household}/notes/{note}', [NoteController::class, 'update']);
        Route::delete('/households/{household}/notes/{note}', [NoteController::class, 'destroy']);
    });
});
