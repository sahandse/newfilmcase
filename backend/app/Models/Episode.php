<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Episode extends Model
{
    public $incrementing = false;

    protected $keyType = 'string';

    protected $guarded = [];

    protected function casts(): array
    {
        return ['metadata' => 'array', 'traffic' => 'boolean', 'number' => 'integer', 'season' => 'integer', 'minutes' => 'integer'];
    }
}
