<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Title extends Model
{
    public $incrementing = false;

    protected $keyType = 'string';

    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'omdb' => 'array',
            'upera' => 'array',
            'traffic' => 'boolean',
            'has_dubbed' => 'boolean',
            'has_subtitle' => 'boolean',
            'rating' => 'float',
            'year' => 'integer',
            'revision' => 'integer',
        ];
    }

    public function episodes()
    {
        return $this->hasMany(Episode::class)->orderBy('season')->orderBy('number');
    }

    protected $hidden = ['omdb', 'upera'];
}
