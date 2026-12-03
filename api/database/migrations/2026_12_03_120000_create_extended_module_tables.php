<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('expenses', function (Blueprint $table) {
            $table->id();
            $table->foreignId('household_id')->constrained()->cascadeOnDelete();
            $table->string('title');
            // bill, expense
            $table->string('type', 10)->default('expense');
            $table->string('category', 50)->nullable();
            $table->unsignedInteger('amount_sen'); // dalam sen (RM100.00 = 10000)
            $table->date('spent_at');
            $table->date('due_date')->nullable(); // untuk bil
            // unpaid, paid (khusus bil)
            $table->string('status', 10)->default('paid');
            $table->foreignId('created_by')->constrained('users')->cascadeOnDelete();
            $table->timestamps();

            $table->index(['household_id', 'spent_at']);
        });

        Schema::create('budgets', function (Blueprint $table) {
            $table->id();
            $table->foreignId('household_id')->constrained()->cascadeOnDelete();
            $table->unsignedInteger('month'); // 1-12
            $table->unsignedSmallInteger('year');
            $table->unsignedInteger('amount_sen');
            $table->string('category', 50)->nullable();
            $table->unique(['household_id', 'month', 'year', 'category']);
        });

        Schema::create('inventory_items', function (Blueprint $table) {
            $table->id();
            $table->foreignId('household_id')->constrained()->cascadeOnDelete();
            $table->string('name');
            $table->unsignedInteger('quantity')->default(1);
            $table->string('category', 50)->nullable();
            $table->string('location', 100)->nullable();
            $table->date('purchased_at')->nullable();
            $table->date('warranty_until')->nullable();
            $table->date('expires_at')->nullable();
            $table->foreignId('created_by')->constrained('users')->cascadeOnDelete();
            $table->timestamps();

            $table->index(['household_id', 'category']);
        });

        Schema::create('notes', function (Blueprint $table) {
            $table->id();
            $table->foreignId('household_id')->constrained()->cascadeOnDelete();
            $table->string('title');
            $table->text('body')->nullable();
            $table->string('category', 50)->nullable();
            $table->boolean('is_pinned')->default(false);
            // all, owner_admin (keterlihatan asas; boleh dipertingkat kemudian)
            $table->string('visibility', 20)->default('all');
            $table->foreignId('created_by')->constrained('users')->cascadeOnDelete();
            $table->timestamps();

            $table->index(['household_id', 'is_pinned']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('notes');
        Schema::dropIfExists('inventory_items');
        Schema::dropIfExists('budgets');
        Schema::dropIfExists('expenses');
    }
};
