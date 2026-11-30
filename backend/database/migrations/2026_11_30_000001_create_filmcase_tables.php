<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('users', function (Blueprint $t) {
            $t->string('email')->nullable()->change();
            $t->boolean('is_admin')->default(false);
            $t->string('phone')->nullable()->unique();
            $t->string('provider')->default('admin');
            $t->string('subject')->nullable();
            $t->unique(['provider', 'subject']);
        });
        Schema::create('titles', function (Blueprint $t) {
            $t->uuid('id')->primary();
            $t->string('imdb_id')->nullable()->unique();
            $t->string('upera_id')->nullable()->unique();
            $t->string('owner')->nullable();
            $t->string('title');
            $t->string('original_title')->default('');
            $t->string('type')->default('movie');
            $t->text('synopsis')->nullable();
            $t->string('genre')->default('');
            $t->unsignedSmallInteger('year')->nullable();
            $t->decimal('rating', 3, 1)->default(0);
            $t->text('poster_url')->nullable();
            $t->text('backdrop_url')->nullable();
            $t->text('trailer_url')->nullable();
            $t->boolean('has_dubbed')->default(false);
            $t->boolean('has_subtitle')->default(false);
            $t->boolean('traffic')->default(false);
            $t->string('status')->default('draft')->index();
            $t->json('omdb')->nullable();
            $t->json('upera')->nullable();
            $t->unsignedInteger('revision')->default(1);
            $t->timestamps();
        });
        Schema::create('episodes', function (Blueprint $t) {
            $t->uuid('id')->primary();
            $t->foreignUuid('title_id')->constrained('titles')->cascadeOnDelete();
            $t->string('upera_id')->unique();
            $t->string('owner')->nullable();
            $t->boolean('traffic')->default(false);
            $t->unsignedInteger('season')->default(1);
            $t->unsignedInteger('number');
            $t->string('title');
            $t->unsignedInteger('minutes')->default(0);
            $t->text('image_url')->nullable();
            $t->json('metadata')->nullable();
            $t->timestamps();
        });
        Schema::create('editorials', function (Blueprint $t) {
            $t->string('id')->primary();
            $t->string('kind')->index();
            $t->string('title', 600);
            $t->text('summary')->nullable();
            $t->text('source_url');
            $t->text('image_url')->nullable();
            $t->date('event_date')->nullable();
            $t->string('region')->default('');
            $t->integer('rank_no')->nullable();
            $t->bigInteger('gross_usd')->nullable();
            $t->integer('previous_rank')->nullable();
            $t->string('status')->default('draft');
            $t->boolean('manual')->default(true);
            $t->unsignedInteger('revision')->default(1);
            $t->timestamps();
        });
        Schema::create('api_tokens', function (Blueprint $t) {
            $t->id();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->string('hash', 64)->unique();
            $t->timestamp('expires_at');
        });
        Schema::create('otp_challenges', function (Blueprint $t) {
            $t->uuid('id')->primary();
            $t->string('channel');
            $t->string('target');
            $t->string('hash');
            $t->unsignedTinyInteger('attempts')->default(0);
            $t->boolean('consumed')->default(false);
            $t->timestamp('expires_at');
        });
        Schema::create('auth_flows', function (Blueprint $t) {
            $t->uuid('id')->primary();
            $t->string('kind');
            $t->string('secret_hash', 64);
            $t->string('code')->nullable()->unique();
            $t->foreignId('user_id')->nullable()->constrained()->cascadeOnDelete();
            $t->boolean('consumed')->default(false);
            $t->timestamp('expires_at');
        });
    }

    public function down(): void
    {
        foreach (['auth_flows', 'otp_challenges', 'api_tokens', 'editorials', 'episodes', 'titles'] as $table) {
            Schema::dropIfExists($table);
        }Schema::table('users', function (Blueprint $t) {
            $t->dropUnique(['provider', 'subject']);
            $t->dropColumn(['is_admin', 'phone', 'provider', 'subject']);
        });
    }
};
