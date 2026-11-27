<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('employees', function (Blueprint $table) {
            $table->id();
            $table->string('employee_code', 16)->unique();
            $table->string('first_name', 60);
            $table->string('last_name', 60);
            $table->string('email', 190)->unique();
            $table->string('phone', 24)->nullable();
            $table->string('department', 40);
            $table->string('designation', 80);
            $table->date('joined_on');
            $table->string('status', 10)->default('active');
            $table->timestamps();

            // Supports the highlight rule and status filtering.
            $table->index(['status', 'joined_on']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('employees');
    }
};
