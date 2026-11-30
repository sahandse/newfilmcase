<?php

use App\Models\Editorial;
use App\Models\User;
use Illuminate\Support\Arr;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Schedule;

Artisan::command('filmcase:admin {email}', function () {
    $password = $this->secret('رمز مدیر (حداقل ۱۲ نویسه)');
    if (strlen($password ?? '') < 12) {
        $this->error('رمز کوتاه است.');

        return 1;
    }User::updateOrCreate(['email' => $this->argument('email'), 'provider' => 'admin'], ['name' => 'مدیر فیلم کیس', 'password' => Hash::make($password), 'is_admin' => true]);
    $this->info('حساب مدیر آماده شد.');
});
Artisan::command('filmcase:cinema-sync', function () {
    $data = Http::timeout(30)->get(config('filmcase.feed_url'))->throw()->json();
    if (! is_array($data['items'] ?? null)) {
        $this->error('ساختار خوراک معتبر نیست؛ اطلاعات قبلی حفظ شد.');

        return 1;
    }
    $count = 0;
    foreach ($data['items'] as $entry) {
        if (! in_array($entry['kind'] ?? '', ['news', 'calendar', 'boxoffice']) || empty($entry['id']) || empty($entry['title'])) {
            continue;
        }$old = Editorial::find($entry['id']);
        if ($old?->manual) {
            continue;
        }
        $values = Arr::only($entry, ['kind', 'title', 'summary', 'source_url', 'image_url', 'event_date', 'region', 'rank_no', 'gross_usd', 'previous_rank']);
        $validator = validator($values, ['kind' => 'required|in:news,calendar,boxoffice', 'title' => 'required|string|max:600', 'source_url' => 'required|url:https', 'image_url' => 'nullable|url:https', 'event_date' => 'required|date_format:Y-m-d']);
        if ($validator->fails()) {
            continue;
        }
        Editorial::updateOrCreate(['id' => $entry['id']], [...$values, 'status' => 'published', 'manual' => false, 'revision' => ($old?->revision ?? 0) + 1]);
        $count++;
    }$this->info('محتواهای همگام‌شده: '.$count);
});
Schedule::command('filmcase:cinema-sync')->everySixHours()->withoutOverlapping();
Schedule::call(function () {
    foreach (['api_tokens', 'otp_challenges', 'auth_flows'] as $table) {
        DB::table($table)->where('expires_at', '<', now()->subDay())->delete();
    }
})->daily();
