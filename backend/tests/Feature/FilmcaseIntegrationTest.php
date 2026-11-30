<?php

namespace Tests\Feature;

use App\Models\Editorial;
use App\Models\Title;
use App\Models\User;
use App\Services\ImportTitle;
use App\Services\Upera;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Str;
use Symfony\Component\HttpKernel\Exception\HttpException;
use Tests\TestCase;

class FilmcaseIntegrationTest extends TestCase
{
    use RefreshDatabase;

    private function title(array $data = []): Title
    {
        return Title::create(['id' => (string) Str::uuid(), 'title' => 'عنوان آزمایشی', 'type' => 'movie', 'upera_id' => 'provider-id', 'traffic' => true, ...$data]);
    }

    private function providers(bool $traffic = true): void
    {
        config(['filmcase.omdb_key' => 'test-key', 'filmcase.upera_ref' => 'test-ref']);
        Http::preventStrayRequests();
        Http::fake(['www.omdbapi.com/*' => Http::response(['Response' => 'True', 'imdbID' => 'tt1375666', 'Title' => 'Inception', 'Type' => 'movie', 'Year' => '2010', 'imdbRating' => '8.8', 'Genre' => 'Action', 'Plot' => 'Original plot', 'Poster' => 'N/A', 'Director' => 'Christopher Nolan', 'Actors' => 'Cast', 'Awards' => 'Awards', 'Ratings' => [['Source' => 'IMDb', 'Value' => '8.8/10']]]),
            'seeko.film/api/v1/get/getAllTitles*' => Http::response(['status' => 'success', 'data' => ['all_titles' => ['data' => [['id' => 'provider-id', 'imdb' => 'tt1375666', 'type' => 'movie', 'name_fa' => 'آغاز', 'overview_fa' => 'خلاصه فارسی', 'owner' => 2, 'traffic' => (int) $traffic, 'poster' => 'poster.jpg']]], 'cdn' => ['poster' => 'https://images.example.com/']]]),
            'seeko.film/api/v1/ghost/get/movie/*' => Http::response(['status' => 'success', 'data' => ['movie' => ['id' => 'provider-id', 'owner' => 2]]]),
            'seeko.film/api/v1/ghost/get/getaffiliatelinks*' => Http::response(['status' => 'success', 'data' => ['streams' => [['quality' => '1080p', 'url' => 'https://media.example.com/video.mp4']], 'downloads' => [['quality' => '720p', 'url' => 'https://media.example.com/file.mp4']]]]),
        ]);
    }

    public function test_guest_and_member_cannot_change_admin_content(): void
    {
        $this->get('/admin')->assertRedirect('/admin/login');
        $this->post('/admin/import', ['imdb_id' => 'tt1375666', 'traffic' => 1])->assertRedirect('/admin/login');
        $this->actingAs(User::factory()->create())->get('/admin')->assertForbidden();
    }

    public function test_admin_can_import_publish_and_both_clients_receive_same_title(): void
    {
        $this->providers();
        $admin = User::factory()->create(['is_admin' => true]);
        $this->actingAs($admin)->post('/admin/import', ['imdb_id' => 'tt1375666', 'traffic' => 1])->assertRedirect();
        $title = Title::sole();
        $this->assertSame('آغاز', $title->title);
        $this->assertSame('Christopher Nolan', $title->omdb['Director']);
        $this->assertSame('2', $title->owner);
        $this->assertSame('https://images.example.com/poster.jpg', $title->poster_url);
        $this->getJson('/api/v1/catalog')->assertJsonCount(0, 'items');
        $this->getJson('/api/v1/catalog/'.$title->id)->assertNotFound();
        $this->post('/admin/titles/'.$title->id, ['title' => 'تلقین', 'synopsis' => 'خلاصه', 'genre' => 'اکشن', 'status' => 'published', 'revision' => $title->revision])->assertRedirect('/admin');
        $this->getJson('/api/v1/catalog')->assertJsonPath('items.0.title', 'تلقین')->assertJsonMissingPath('items.0.omdb');
        $this->getJson('/api/v1/catalog/'.$title->id)->assertJsonPath('item.title', 'تلقین');
        $this->postJson('/api/v1/catalog/'.$title->id.'/playback', [])->assertOk()->assertJsonPath('sources.1080p', 'https://media.example.com/video.mp4')->assertJsonPath('downloads.720p', 'https://media.example.com/file.mp4');
    }

    public function test_stale_revision_cannot_overwrite_newer_title(): void
    {
        $admin = User::factory()->create(['is_admin' => true]);
        $t = $this->title(['revision' => 2]);
        $this->actingAs($admin)->post('/admin/titles/'.$t->id, ['title' => 'قدیمی', 'status' => 'published', 'revision' => 1])->assertConflict();
        $this->assertSame('عنوان آزمایشی', $t->fresh()->title);
    }

    public function test_paid_content_never_calls_free_link_method(): void
    {
        $this->providers(false);
        $t = $this->title(['traffic' => false, 'status' => 'published']);
        $this->postJson('/api/v1/catalog/'.$t->id.'/playback')->assertForbidden();
        Http::assertNothingSent();
    }

    public function test_missing_provider_key_does_not_insert_partial_title(): void
    {
        Http::preventStrayRequests();
        $this->expectException(HttpException::class);
        app(ImportTitle::class)->run('tt1375666');
    }

    public function test_otp_is_consumed_once_and_bad_attempts_remain_counted(): void
    {
        $id = (string) Str::uuid();
        DB::table('otp_challenges')->insert(['id' => $id, 'channel' => 'sms', 'target' => '09123456789', 'hash' => Hash::make('123456'), 'expires_at' => now()->addMinutes(2)]);
        $this->postJson('/api/v1/otp/verify', ['id' => $id, 'code' => '000000'])->assertUnauthorized();
        $this->assertDatabaseHas('otp_challenges', ['id' => $id, 'attempts' => 1]);
        $r = $this->postJson('/api/v1/otp/verify', ['id' => $id, 'code' => '123456'])->assertOk();
        $token = $r->json('token');
        $this->assertNotEmpty($token);
        $this->assertDatabaseMissing('api_tokens', ['hash' => $token]);
        $this->postJson('/api/v1/otp/verify', ['id' => $id, 'code' => '123456'])->assertUnauthorized();
        $this->withToken($token)->postJson('/api/v1/me')->assertJsonPath('user.phone', '09123456789');
        $this->withToken($token)->postJson('/api/v1/logout')->assertOk();
        $this->withToken($token)->postJson('/api/v1/me')->assertUnauthorized();
    }

    public function test_device_approval_requires_login_and_poll_secret_is_single_use(): void
    {
        $f = $this->postJson('/api/v1/flow/device')->assertOk()->json();
        $this->postJson('/api/v1/device/approve', ['code' => $f['user_code']])->assertUnauthorized();
        $this->postJson('/api/v1/flow/poll/status', ['id' => $f['id'], 'secret' => 'wrong'])->assertUnauthorized();
        $user = User::factory()->create();
        DB::table('auth_flows')->where('id', $f['id'])->update(['user_id' => $user->id]);
        $this->postJson('/api/v1/flow/poll/status', ['id' => $f['id'], 'secret' => $f['secret']])->assertJsonPath('status', 'approved');
        $this->postJson('/api/v1/flow/poll/status', ['id' => $f['id'], 'secret' => $f['secret']])->assertUnauthorized();
    }

    public function test_editorial_is_central_and_drafts_are_private(): void
    {
        $admin = User::factory()->create(['is_admin' => true]);
        $this->actingAs($admin)->post('/admin/editorial', ['kind' => 'calendar', 'title' => 'اکران فیلم', 'event_date' => '2026-11-30', 'source_url' => 'https://example.com/source', 'status' => 'published'])->assertRedirect();
        $this->getJson('/api/v1/cinema')->assertJsonPath('items.0.event_date', '2026-11-30');
        $this->postJson('/api/v1/bridge?action=editorial/list', ['kind' => 'calendar'])->assertJsonPath('items.0.title', 'اکران فیلم');
        $entry = Editorial::sole();
        $this->post('/admin/editorial', ['id' => $entry->id, 'revision' => $entry->revision, 'kind' => 'calendar', 'title' => 'پیش‌نویس', 'event_date' => '2026-11-30', 'source_url' => 'https://example.com/source', 'status' => 'draft'])->assertRedirect();
        $this->getJson('/api/v1/cinema')->assertJsonCount(0, 'items');
    }

    public function test_unrecognized_link_schema_fails_closed(): void
    {
        $this->expectException(HttpException::class);
        app(Upera::class)->normalizeLinks(['unexpected' => 'https://example.com/unknown']);
    }

    public function test_dashboard_renders_without_exposing_provider_keys(): void
    {
        config(['filmcase.omdb_key' => 'secret-must-not-render']);
        $this->actingAs(User::factory()->create(['is_admin' => true]))->get('/admin')->assertOk()->assertSee('فیلم کیس')->assertDontSee('secret-must-not-render');
    }
}
