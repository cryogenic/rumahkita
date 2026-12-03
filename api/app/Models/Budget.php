<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Budget extends Model
{
    protected $fillable = ['household_id', 'month', 'year', 'amount_sen', 'category'];
}
