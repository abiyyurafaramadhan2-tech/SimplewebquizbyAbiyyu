#!/bin/bash
# ═══════════════════════════════════════════════════
#  ChubbyGenius AI — Auto Setup
#  Satu file ini menulis SELURUH proyek otomatis
#  Jalankan: bash setup.sh
#  Waktu: 10-15 menit
# ═══════════════════════════════════════════════════

# Jangan stop saat error kecil
set +e

# ── Warna untuk terminal ────────────────────────────
G='\033[0;32m'; Y='\033[1;33m'; R='\033[0;31m'; B='\033[0;34m'; N='\033[0m'
ok()   { echo -e "${G}  ✅ $1${N}"; }
warn() { echo -e "${Y}  ⚠  $1${N}"; }
err()  { echo -e "${R}  ❌ $1${N}"; }
step() { echo -e "\n${B}━━ $1 ━━${N}"; }

echo ""
echo "╔══════════════════════════════════════════╗"
echo "║   🧠  ChubbyGenius AI  —  Auto Setup     ║"
echo "║   Tunggu ~15 menit. Jangan tutup!        ║"
echo "╚══════════════════════════════════════════╝"
echo ""

# ══════════════════════════════════════════════
# STEP 1 — CEK PHP
# ══════════════════════════════════════════════
step "1/8  Cek PHP"

PHP_OK=0
for bin in php8.3 php8.2 php8.1 php; do
    if command -v "$bin" >/dev/null 2>&1; then
        VER=$($bin -r "echo PHP_MAJOR_VERSION.'.'.PHP_MINOR_VERSION;" 2>/dev/null)
        MAJOR=$($bin -r "echo PHP_MAJOR_VERSION;" 2>/dev/null)
        if [ "$MAJOR" -ge "8" ] 2>/dev/null; then
            PHP_CMD=$bin
            PHP_OK=1
            break
        fi
    fi
done

if [ $PHP_OK -eq 0 ]; then
    warn "PHP 8+ tidak ditemukan. Mencoba install..."
    sudo apt-get update -qq 2>/dev/null
    sudo apt-get install -y -qq php8.3-cli php8.3-mbstring php8.3-xml \
        php8.3-sqlite3 php8.3-curl php8.3-zip php8.3-bcmath 2>/dev/null
    if command -v php8.3 >/dev/null 2>&1; then
        PHP_CMD=php8.3; PHP_OK=1
    elif command -v php >/dev/null 2>&1; then
        PHP_CMD=php; PHP_OK=1
    fi
fi

if [ $PHP_OK -eq 0 ]; then
    err "PHP tidak bisa diinstall. Coba refresh Codespaces."
    exit 1
fi

# Buat alias agar bisa pakai 'php' langsung
alias php=$PHP_CMD
export PHP_CMD

ok "PHP: $($PHP_CMD --version | head -1)"

# ══════════════════════════════════════════════
# STEP 2 — CEK COMPOSER
# ══════════════════════════════════════════════
step "2/8  Cek Composer"

if ! command -v composer >/dev/null 2>&1; then
    warn "Composer tidak ada. Menginstall..."
    curl -sS https://getcomposer.org/installer -o /tmp/cinstall.php
    $PHP_CMD /tmp/cinstall.php --quiet
    sudo mv composer.phar /usr/local/bin/composer
    sudo chmod +x /usr/local/bin/composer
fi

if command -v composer >/dev/null 2>&1; then
    ok "Composer: OK"
else
    err "Composer gagal. Coba refresh Codespaces."
    exit 1
fi

# ══════════════════════════════════════════════
# STEP 3 — CEK NODE
# ══════════════════════════════════════════════
step "3/8  Cek Node.js"

if ! command -v node >/dev/null 2>&1; then
    err "Node.js tidak ada. Codespaces harusnya sudah punya Node."
    err "Coba: Tutup Codespace → Buka lagi → Jalankan setup.sh lagi"
    exit 1
fi

ok "Node: $(node --version)  npm: $(npm --version)"

# ══════════════════════════════════════════════
# STEP 4 — BUAT LARAVEL
# ══════════════════════════════════════════════
step "4/8  Buat Project Laravel 11"

if [ -f "artisan" ]; then
    warn "Laravel sudah ada. Melanjutkan tanpa install ulang."
else
    echo "  ⏳ Download Laravel... (2-4 menit)"
    composer create-project laravel/laravel . "^11.0" \
        --prefer-dist --no-interaction --no-progress 2>&1 | grep -E "^(  - |✔|Created)" | head -20

    if [ ! -f "artisan" ]; then
        err "Laravel gagal. Coba jalankan: bash setup.sh lagi"
        exit 1
    fi
    ok "Laravel 11 berhasil dibuat"
fi

# ══════════════════════════════════════════════
# STEP 5 — INSTALL BREEZE + PACKAGES
# ══════════════════════════════════════════════
step "5/8  Install Breeze + React + Framer Motion"

if [ ! -d "vendor/laravel/breeze" ]; then
    echo "  ⏳ Install Breeze..."
    composer require laravel/breeze "^2.0" --no-interaction -q
    $PHP_CMD artisan breeze:install react --no-interaction
    ok "Breeze + React terpasang"
else
    warn "Breeze sudah ada. Skip."
fi

echo "  ⏳ Install npm packages..."
npm install --legacy-peer-deps --silent 2>/dev/null
npm install framer-motion@"^11.0.0" --legacy-peer-deps --silent 2>/dev/null
ok "npm packages siap"

# ══════════════════════════════════════════════
# STEP 6 — TULIS SEMUA FILE PROYEK
# ══════════════════════════════════════════════
step "6/8  Menulis file proyek..."

mkdir -p app/Services app/Http/Controllers app/Models config
mkdir -p database/migrations resources/js/Pages resources/js/Components resources/js/Layouts

echo "  📝 Menulis file PHP..."

# ────────────────────────────────────────────
# routes/web.php
# ────────────────────────────────────────────
cat > routes/web.php << 'PHPEOF'
<?php

use App\Http\Controllers\QuizController;
use App\Http\Controllers\LeaderboardController;
use App\Http\Controllers\ProfileController;
use Illuminate\Support\Facades\Route;
use Inertia\Inertia;

Route::get('/', fn() => Inertia::render('Welcome'))->name('home');

Route::middleware(['auth', 'verified'])->group(function () {
    Route::get('/dashboard', [QuizController::class, 'dashboard'])->name('dashboard');

    Route::prefix('quiz')->name('quiz.')->group(function () {
        Route::post('/start',           [QuizController::class, 'start'])->name('start');
        Route::get('/arena/{token}',    [QuizController::class, 'arena'])->name('arena');
        Route::post('/answer/{token}',  [QuizController::class, 'answer'])->name('answer');
        Route::post('/finish/{token}',  [QuizController::class, 'finish'])->name('finish');
        Route::post('/quit/{token}',    [QuizController::class, 'quit'])->name('quit');
    });

    Route::get('/leaderboard', [LeaderboardController::class, 'index'])->name('leaderboard');

    Route::get('/profile',    [ProfileController::class, 'edit'])->name('profile.edit');
    Route::patch('/profile',  [ProfileController::class, 'update'])->name('profile.update');
    Route::delete('/profile', [ProfileController::class, 'destroy'])->name('profile.destroy');
});

require __DIR__ . '/auth.php';
PHPEOF

# ────────────────────────────────────────────
# config/quiz.php
# ────────────────────────────────────────────
cat > config/quiz.php << 'PHPEOF'
<?php
return [
    'questions' => (int) env('QUIZ_QUESTIONS', 10),
    'time'      => (int) env('QUIZ_TIME', 30),
    'streak'    => (int) env('QUIZ_STREAK', 3),
];
PHPEOF

# ────────────────────────────────────────────
# app/Models/User.php  (override)
# ────────────────────────────────────────────
cat > app/Models/User.php << 'PHPEOF'
<?php
namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;

class User extends Authenticatable
{
    use HasFactory, Notifiable;

    protected $fillable = [
        'name', 'email', 'password',
        'avatar_emoji', 'avatar_color',
        'total_score', 'total_sessions', 'best_streak',
    ];

    protected $hidden   = ['password', 'remember_token'];
    protected $casts    = ['email_verified_at' => 'datetime', 'password' => 'hashed'];
}
PHPEOF

# ────────────────────────────────────────────
# app/Models/QuizSession.php
# ────────────────────────────────────────────
cat > app/Models/QuizSession.php << 'PHPEOF'
<?php
namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class QuizSession extends Model
{
    protected $fillable = [
        'user_id','token','grade','subject','language','mode',
        'difficulty','current_q','correct','incorrect',
        'streak','max_streak','score','time_spent',
        'questions','log','status','finished_at',
    ];

    protected $casts = [
        'questions'   => 'array',
        'log'         => 'array',
        'finished_at' => 'datetime',
    ];

    public function user() { return $this->belongsTo(User::class); }
}
PHPEOF

# ────────────────────────────────────────────
# app/Models/Leaderboard.php
# ────────────────────────────────────────────
cat > app/Models/Leaderboard.php << 'PHPEOF'
<?php
namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Leaderboard extends Model
{
    protected $fillable = [
        'user_id','session_id','grade','subject','mode',
        'score','correct','total','max_streak','time_spent','accuracy',
    ];

    protected $casts = ['accuracy' => 'float'];

    public function user() { return $this->belongsTo(User::class); }
}
PHPEOF

# ────────────────────────────────────────────
# app/Models/AiLog.php
# ────────────────────────────────────────────
cat > app/Models/AiLog.php << 'PHPEOF'
<?php
namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class AiLog extends Model
{
    protected $fillable = [
        'user_id','provider','action','tokens','ms','success','error',
    ];
    protected $casts = ['success' => 'boolean'];
}
PHPEOF

# ────────────────────────────────────────────
# app/Services/AiQuestionService.php
# ────────────────────────────────────────────
cat > app/Services/AiQuestionService.php << 'PHPEOF'
<?php
namespace App\Services;

use App\Models\AiLog;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

class AiQuestionService
{
    private array $subjects = [
        'math'       => ['id' => 'Matematika',          'en' => 'Mathematics'],
        'science'    => ['id' => 'IPA',                 'en' => 'Natural Science'],
        'indonesian' => ['id' => 'Bahasa Indonesia',    'en' => 'Indonesian Language'],
        'english'    => ['id' => 'Bahasa Inggris',      'en' => 'English Language'],
        'history'    => ['id' => 'Sejarah',             'en' => 'History'],
        'civics'     => ['id' => 'PKN',                 'en' => 'Civic Education'],
        'geography'  => ['id' => 'Geografi',            'en' => 'Geography'],
        'biology'    => ['id' => 'Biologi',             'en' => 'Biology'],
        'chemistry'  => ['id' => 'Kimia',               'en' => 'Chemistry'],
        'physics'    => ['id' => 'Fisika',              'en' => 'Physics'],
        'economics'  => ['id' => 'Ekonomi',             'en' => 'Economics'],
        'arts'       => ['id' => 'Seni Budaya',         'en' => 'Arts'],
    ];

    private array $diffText = [
        1 => 'sangat mudah, konsep dasar, langsung',
        2 => 'sedang, perlu pemahaman, ada hitungan',
        3 => 'sulit, analitis, multi-langkah',
    ];

    public function generateQuestions(
        string $grade, string $subject, string $lang,
        int $difficulty, int $count, ?int $userId = null
    ): array {
        $gradeNum  = (int) filter_var($grade, FILTER_SANITIZE_NUMBER_INT);
        $mapel     = $this->subjects[$subject][$lang] ?? $subject;
        $diff      = $this->diffText[$difficulty] ?? $this->diffText[1];
        $langNote  = $lang === 'id'
            ? 'Semua pertanyaan dan jawaban HARUS dalam Bahasa Indonesia.'
            : 'All questions and answers MUST be in English.';

        $prompt = <<<PROMPT
Kamu adalah guru ahli. Buat soal quiz untuk kelas {$gradeNum} Indonesia.
Mata pelajaran: {$mapel}
Tingkat kesulitan: {$diff}
{$langNote}

Buat tepat {$count} soal pilihan ganda. Balas HANYA dengan JSON ini, tanpa teks lain:

{"questions":[{"id":1,"question":"...","options":{"A":"...","B":"...","C":"...","D":"..."},"correct":"A","explanation":"...","topic":"..."}]}

ATURAN:
- Buat {$count} soal berbeda topiknya
- Semua pilihan harus masuk akal
- Sesuai kurikulum kelas {$gradeNum} Indonesia
- Jawaban benar tidak selalu A
- JSON valid saja, tidak ada markdown
PROMPT;

        $t = microtime(true);
        try {
            $raw  = $this->callAI($prompt);
            $qs   = $this->parse($raw);
            $ms   = (int)((microtime(true) - $t) * 1000);
            $this->log($userId, 'generate', $ms, true);
            return $qs;
        } catch (\Throwable $e) {
            $ms = (int)((microtime(true) - $t) * 1000);
            $this->log($userId, 'generate', $ms, false, $e->getMessage());
            throw $e;
        }
    }

    public function explain(string $question, string $correct, string $wrong, string $lang): string
    {
        $gradeWord = $lang === 'id' ? 'murid' : 'student';
        $prompt    = $lang === 'id'
            ? "Kamu adalah tutor AI lucu. Seorang murid menjawab salah.\nPertanyaan: {$question}\nJawaban benar: {$correct}\nJawaban murid: {$wrong}\n\nTulis penjelasan 2-3 kalimat dalam Bahasa Indonesia informal yang lucu dan menyemangati. Jelaskan kenapa {$correct} benar dengan analogi sederhana. Akhiri dengan emoji. Teks biasa saja."
            : "You are a funny AI tutor. A student answered wrong.\nQuestion: {$question}\nCorrect: {$correct}\nStudent's answer: {$wrong}\n\nWrite 2-3 sentences in casual English. Explain why {$correct} is correct with a fun analogy. End with an emoji. Plain text only.";

        try {
            return trim($this->callAI($prompt, 300));
        } catch (\Throwable) {
            return $lang === 'id'
                ? "Hampir! Jawaban benarnya {$correct}. Tetap semangat! 💪"
                : "So close! The correct answer is {$correct}. Keep going! 💪";
        }
    }

    private function callAI(string $prompt, int $maxTokens = 3000): string
    {
        return env('AI_PROVIDER', 'gemini') === 'openai'
            ? $this->openai($prompt, $maxTokens)
            : $this->gemini($prompt, $maxTokens);
    }

    private function gemini(string $prompt, int $max): string
    {
        $key   = env('GEMINI_API_KEY');
        $model = env('GEMINI_MODEL', 'gemini-1.5-flash');
        $r = Http::timeout(60)->post(
            "https://generativelanguage.googleapis.com/v1beta/models/{$model}:generateContent?key={$key}",
            [
                'contents'         => [['parts' => [['text' => $prompt]]]],
                'generationConfig' => ['maxOutputTokens' => $max, 'temperature' => 0.7],
            ]
        );
        if ($r->failed()) throw new \RuntimeException('Gemini error: ' . $r->status());
        return $r->json('candidates.0.content.parts.0.text', '{}');
    }

    private function openai(string $prompt, int $max): string
    {
        $r = Http::withToken(env('OPENAI_API_KEY'))->timeout(60)->post(
            'https://api.openai.com/v1/chat/completions',
            [
                'model'      => env('OPENAI_MODEL', 'gpt-4o-mini'),
                'messages'   => [['role' => 'user', 'content' => $prompt]],
                'max_tokens' => $max,
            ]
        );
        if ($r->failed()) throw new \RuntimeException('OpenAI error: ' . $r->status());
        return $r->json('choices.0.message.content', '{}');
    }

    private function parse(string $raw): array
    {
        $clean = trim(preg_replace('/```json|```/', '', $raw));
        $data  = json_decode($clean, true);

        if (json_last_error() !== JSON_ERROR_NONE || empty($data['questions'])) {
            throw new \RuntimeException('AI tidak menghasilkan JSON valid. Cek API Key.');
        }

        return array_values(array_map(fn($q, $i) => [
            'id'          => $i + 1,
            'question'    => $q['question']      ?? "Soal " . ($i + 1),
            'options'     => $q['options']        ?? ['A'=>'A','B'=>'B','C'=>'C','D'=>'D'],
            'correct'     => strtoupper($q['correct'] ?? 'A'),
            'explanation' => $q['explanation']    ?? '',
            'topic'       => $q['topic']          ?? '',
            'answered'    => null,
            'is_correct'  => null,
        ], $data['questions'], array_keys($data['questions'])));
    }

    private function log(?int $uid, string $action, int $ms, bool $ok, string $err = ''): void
    {
        try {
            AiLog::create([
                'user_id'  => $uid,
                'provider' => env('AI_PROVIDER', 'gemini'),
                'action'   => $action,
                'ms'       => $ms,
                'success'  => $ok,
                'error'    => $err ?: null,
            ]);
        } catch (\Throwable) {}
    }
}
PHPEOF

# ────────────────────────────────────────────
# app/Http/Controllers/QuizController.php
# ────────────────────────────────────────────
cat > app/Http/Controllers/QuizController.php << 'PHPEOF'
<?php
namespace App\Http\Controllers;

use App\Models\QuizSession;
use App\Models\Leaderboard;
use App\Services\AiQuestionService;
use Illuminate\Http\Request;
use Illuminate\Support\Str;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use Inertia\Inertia;

class QuizController extends Controller
{
    public function __construct(private AiQuestionService $ai) {}

    public function dashboard()
    {
        $user = Auth::user();
        $rank = Leaderboard::where('score', '>', $user->total_score ?? 0)->count() + 1;

        return Inertia::render('Dashboard', [
            'user' => [
                'name'          => $user->name,
                'avatar_emoji'  => $user->avatar_emoji  ?? '🧠',
                'avatar_color'  => $user->avatar_color  ?? '#6366f1',
                'total_score'   => $user->total_score   ?? 0,
                'total_sessions'=> $user->total_sessions ?? 0,
                'best_streak'   => $user->best_streak   ?? 0,
                'rank'          => $rank,
            ],
        ]);
    }

    public function start(Request $request)
    {
        $v = $request->validate([
            'grade'    => 'required|string',
            'subject'  => 'required|string',
            'language' => 'required|in:id,en',
            'mode'     => 'required|in:learning,exam',
        ]);

        $user = Auth::user();

        try {
            $questions = $this->ai->generateQuestions(
                grade:      $v['grade'],
                subject:    $v['subject'],
                lang:       $v['language'],
                difficulty: 1,
                count:      config('quiz.questions', 10),
                userId:     $user->id,
            );
        } catch (\Throwable $e) {
            return back()->withErrors(['ai' => $e->getMessage()]);
        }

        $session = QuizSession::create([
            'user_id'    => $user->id,
            'token'      => Str::random(32),
            'grade'      => $v['grade'],
            'subject'    => $v['subject'],
            'language'   => $v['language'],
            'mode'       => $v['mode'],
            'difficulty' => 1,
            'questions'  => $questions,
            'log'        => [],
        ]);

        return redirect()->route('quiz.arena', $session->token);
    }

    public function arena(string $token)
    {
        $s = QuizSession::where('token', $token)
            ->where('user_id', Auth::id())
            ->where('status', 'active')
            ->firstOrFail();

        return Inertia::render('QuizArena', [
            'session' => [
                'id'         => $s->id,
                'token'      => $s->token,
                'grade'      => $s->grade,
                'subject'    => $s->subject,
                'language'   => $s->language,
                'mode'       => $s->mode,
                'difficulty' => $s->difficulty,
                'current_q'  => $s->current_q,
                'score'      => $s->score,
                'streak'     => $s->streak,
                'questions'  => $s->questions,
            ],
            'config' => [
                'time'          => config('quiz.time', 30),
                'streak'        => config('quiz.streak', 3),
                'totalQuestions'=> count($s->questions),
            ],
        ]);
    }

    public function answer(Request $request, string $token)
    {
        $v = $request->validate([
            'qi'        => 'required|integer|min:0',
            'answer'    => 'required|in:A,B,C,D',
            'time_taken'=> 'required|integer|min:0|max:60',
        ]);

        $s = QuizSession::where('token', $token)
            ->where('user_id', Auth::id())
            ->where('status', 'active')
            ->lockForUpdate()
            ->firstOrFail();

        $qs = $s->questions;
        $qi = $v['qi'];

        if (!isset($qs[$qi]) || $qs[$qi]['answered'] !== null) {
            return response()->json(['error' => 'Invalid'], 422);
        }

        $q         = $qs[$qi];
        $correct   = $v['answer'] === $q['correct'];
        $time      = $v['time_taken'];
        $baseScore = $correct ? 100 : 0;
        $timeBonus = $correct ? max(0, (30 - $time) * 2) : 0;
        $stkBonus  = ($correct && $s->streak >= 2) ? 50 : 0;
        $earned    = $baseScore + $timeBonus + $stkBonus;
        $newStreak = $correct ? $s->streak + 1 : 0;
        $maxStreak = max($s->max_streak, $newStreak);

        $qs[$qi]['answered']  = $v['answer'];
        $qs[$qi]['is_correct']= $correct;

        $log   = $s->log ?? [];
        $log[] = [
            'qi'      => $qi,
            'answer'  => $v['answer'],
            'correct' => $q['correct'],
            'ok'      => $correct,
            'time'    => $time,
            'earned'  => $earned,
        ];

        $newDiff = $s->difficulty;
        if ($newStreak >= config('quiz.streak', 3) && $s->difficulty < 3) {
            $newDiff = min(3, $s->difficulty + 1);
        }

        $s->update([
            'questions'  => $qs,
            'log'        => $log,
            'current_q'  => $qi + 1,
            'correct'    => $s->correct   + ($correct ? 1 : 0),
            'incorrect'  => $s->incorrect + ($correct ? 0 : 1),
            'streak'     => $newStreak,
            'max_streak' => $maxStreak,
            'score'      => $s->score + $earned,
            'time_spent' => $s->time_spent + $time,
            'difficulty' => $newDiff,
        ]);

        $explanation = $q['explanation'] ?? '';
        if (!$correct && $s->mode === 'learning') {
            try {
                $explanation = $this->ai->explain(
                    $q['question'],
                    $q['options'][$q['correct']],
                    $q['options'][$v['answer']],
                    $s->language
                );
            } catch (\Throwable) {}
        }

        return response()->json([
            'is_correct'    => $correct,
            'correct_answer'=> $q['correct'],
            'correct_text'  => $q['options'][$q['correct']],
            'explanation'   => $explanation,
            'earned'        => $earned,
            'time_bonus'    => $timeBonus,
            'streak_bonus'  => $stkBonus,
            'new_streak'    => $newStreak,
            'total_score'   => $s->score + $earned,
            'diff_up'       => $newDiff > $s->difficulty,
        ]);
    }

    public function finish(string $token)
    {
        $s = QuizSession::where('token', $token)
            ->where('user_id', Auth::id())
            ->where('status', 'active')
            ->firstOrFail();

        $total    = count($s->questions);
        $accuracy = $total > 0 ? round(($s->correct / $total) * 100, 1) : 0;

        DB::transaction(function () use ($s, $total, $accuracy) {
            $s->update(['status' => 'done', 'finished_at' => now()]);

            Leaderboard::create([
                'user_id'    => $s->user_id,
                'session_id' => $s->id,
                'grade'      => $s->grade,
                'subject'    => $s->subject,
                'mode'       => $s->mode,
                'score'      => $s->score,
                'correct'    => $s->correct,
                'total'      => $total,
                'max_streak' => $s->max_streak,
                'time_spent' => $s->time_spent,
                'accuracy'   => $accuracy,
            ]);

            $user = $s->user;
            $user->increment('total_sessions');
            $user->increment('total_score', $s->score);
            if ($s->max_streak > ($user->best_streak ?? 0)) {
                $user->update(['best_streak' => $s->max_streak]);
            }
        });

        return Inertia::render('QuizResult', [
            'result' => [
                'score'      => $s->score,
                'correct'    => $s->correct,
                'total'      => $total,
                'accuracy'   => $accuracy,
                'max_streak' => $s->max_streak,
                'time'       => $s->time_spent,
                'subject'    => $s->subject,
                'mode'       => $s->mode,
            ],
        ]);
    }

    public function quit(string $token)
    {
        QuizSession::where('token', $token)
            ->where('user_id', Auth::id())
            ->where('status', 'active')
            ->update(['status' => 'quit']);

        return redirect()->route('dashboard');
    }
}
PHPEOF

# ────────────────────────────────────────────
# app/Http/Controllers/LeaderboardController.php
# ────────────────────────────────────────────
cat > app/Http/Controllers/LeaderboardController.php << 'PHPEOF'
<?php
namespace App\Http\Controllers;

use App\Models\Leaderboard;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Inertia\Inertia;

class LeaderboardController extends Controller
{
    public function index(Request $request)
    {
        $period = $request->get('period', 'all');

        $q = Leaderboard::with('user:id,name,avatar_emoji,avatar_color')
            ->orderByDesc('score');

        if ($period === 'today') {
            $q->whereDate('created_at', today());
        } elseif ($period === 'week') {
            $q->whereBetween('created_at', [now()->startOfWeek(), now()->endOfWeek()]);
        } elseif ($period === 'month') {
            $q->whereMonth('created_at', now()->month);
        }

        $entries = $q->take(50)->get()->map(fn($e, $i) => [
            'rank'       => $i + 1,
            'name'       => $e->user?->name ?? 'Unknown',
            'emoji'      => $e->user?->avatar_emoji ?? '🧠',
            'color'      => $e->user?->avatar_color ?? '#6366f1',
            'score'      => $e->score,
            'accuracy'   => $e->accuracy,
            'max_streak' => $e->max_streak,
            'correct'    => $e->correct,
            'total'      => $e->total,
            'subject'    => $e->subject,
            'date'       => $e->created_at->diffForHumans(),
            'is_me'      => $e->user_id === Auth::id(),
        ]);

        $myBest = Leaderboard::where('user_id', Auth::id())->max('score') ?? 0;
        $myRank = Leaderboard::where('score', '>', $myBest)->count() + 1;

        return Inertia::render('Leaderboard', [
            'entries' => $entries,
            'myBest'  => $myBest,
            'myRank'  => $myRank,
            'period'  => $period,
        ]);
    }
}
PHPEOF

# ────────────────────────────────────────────
# Migrations
# ────────────────────────────────────────────
echo "  📝 Menulis migrations..."

cat > database/migrations/2024_01_01_100001_add_avatar_to_users_table.php << 'PHPEOF'
<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void {
        Schema::table('users', function (Blueprint $table) {
            $table->string('avatar_emoji', 10)->default('🧠')->after('email');
            $table->string('avatar_color', 7)->default('#6366f1')->after('avatar_emoji');
            $table->integer('total_score')->default(0)->after('avatar_color');
            $table->integer('total_sessions')->default(0)->after('total_score');
            $table->integer('best_streak')->default(0)->after('total_sessions');
        });
    }
    public function down(): void {
        Schema::table('users', function (Blueprint $table) {
            $table->dropColumn(['avatar_emoji','avatar_color','total_score','total_sessions','best_streak']);
        });
    }
};
PHPEOF

cat > database/migrations/2024_01_01_100002_create_quiz_sessions_table.php << 'PHPEOF'
<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void {
        Schema::create('quiz_sessions', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->string('token', 64)->unique();
            $table->string('grade');
            $table->string('subject');
            $table->string('language', 5)->default('id');
            $table->string('mode', 20)->default('learning');
            $table->integer('difficulty')->default(1);
            $table->integer('current_q')->default(0);
            $table->integer('correct')->default(0);
            $table->integer('incorrect')->default(0);
            $table->integer('streak')->default(0);
            $table->integer('max_streak')->default(0);
            $table->integer('score')->default(0);
            $table->integer('time_spent')->default(0);
            $table->json('questions')->nullable();
            $table->json('log')->nullable();
            $table->string('status', 20)->default('active');
            $table->timestamp('finished_at')->nullable();
            $table->timestamps();
            $table->index(['user_id','status']);
        });
    }
    public function down(): void { Schema::dropIfExists('quiz_sessions'); }
};
PHPEOF

cat > database/migrations/2024_01_01_100003_create_leaderboards_table.php << 'PHPEOF'
<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void {
        Schema::create('leaderboards', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('session_id')->constrained('quiz_sessions')->cascadeOnDelete();
            $table->string('grade');
            $table->string('subject');
            $table->string('mode', 20);
            $table->integer('score');
            $table->integer('correct');
            $table->integer('total');
            $table->integer('max_streak')->default(0);
            $table->integer('time_spent')->default(0);
            $table->decimal('accuracy', 5, 1)->default(0);
            $table->timestamps();
            $table->index('score');
        });
    }
    public function down(): void { Schema::dropIfExists('leaderboards'); }
};
PHPEOF

cat > database/migrations/2024_01_01_100004_create_ai_logs_table.php << 'PHPEOF'
<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void {
        Schema::create('ai_logs', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->nullable()->constrained()->nullOnDelete();
            $table->string('provider', 20);
            $table->string('action', 50);
            $table->integer('tokens')->default(0);
            $table->integer('ms')->default(0);
            $table->boolean('success')->default(true);
            $table->text('error')->nullable();
            $table->timestamps();
        });
    }
    public function down(): void { Schema::dropIfExists('ai_logs'); }
};
PHPEOF

# ────────────────────────────────────────────
# React Components & Pages
# ────────────────────────────────────────────
echo "  📝 Menulis file React..."

cat > resources/js/Layouts/AppLayout.jsx << 'JSXEOF'
import { Head } from '@inertiajs/react';
import { motion } from 'framer-motion';

export default function AppLayout({ title, children }) {
    return (
        <>
            <Head title={`${title} — ChubbyGenius AI`} />
            <div
                className="min-h-screen"
                style={{
                    background: 'radial-gradient(ellipse at 20% 10%, #1e1b4b 0%, #0f172a 50%, #020617 100%)',
                    minHeight: '100vh',
                }}
            >
                {[...Array(12)].map((_, i) => (
                    <motion.div
                        key={i}
                        className="fixed rounded-full pointer-events-none"
                        style={{
                            width:  `${1 + Math.random() * 2}px`,
                            height: `${1 + Math.random() * 2}px`,
                            left:   `${10 + Math.random() * 80}%`,
                            top:    `${5 + Math.random() * 90}%`,
                            background: '#818cf8',
                        }}
                        animate={{ opacity: [0.05, 0.3, 0.05], y: [0, -15, 0] }}
                        transition={{
                            duration: 3 + i * 0.5,
                            repeat: Infinity,
                            delay: i * 0.3,
                        }}
                    />
                ))}
                <div className="relative z-10">{children}</div>
            </div>
        </>
    );
}
JSXEOF

cat > resources/js/Components/ChubbyTutor.jsx << 'JSXEOF'
import { motion, AnimatePresence } from 'framer-motion';
import { useEffect, useState } from 'react';

const MOODS = {
    idle:       { color: '#6366f1', eye: 'normal',  mouth: 'smile',   emoji: '🧠', bounce: false },
    happy:      { color: '#22c55e', eye: 'happy',   mouth: 'big',     emoji: '🎉', bounce: true  },
    cheering:   { color: '#f59e0b', eye: 'star',    mouth: 'wow',     emoji: '🔥', bounce: true  },
    explaining: { color: '#3b82f6', eye: 'normal',  mouth: 'talk',    emoji: '💡', bounce: false },
    sad:        { color: '#ef4444', eye: 'sad',     mouth: 'frown',   emoji: '😅', bounce: false },
    focused:    { color: '#334155', eye: 'glasses', mouth: 'straight',emoji: '🎓', bounce: false },
    urgent:     { color: '#dc2626', eye: 'glasses', mouth: 'worry',   emoji: '⏰', bounce: true  },
    proud:      { color: '#059669', eye: 'glasses', mouth: 'smile',   emoji: '✅', bounce: false },
};

function Eyes({ type }) {
    if (type === 'glasses') return (
        <>
            <rect x="18" y="25" width="19" height="13" rx="4" fill="rgba(200,230,255,0.2)" stroke="#0f172a" strokeWidth="2.5"/>
            <rect x="44" y="25" width="19" height="13" rx="4" fill="rgba(200,230,255,0.2)" stroke="#0f172a" strokeWidth="2.5"/>
            <line x1="37" y1="31" x2="44" y2="31" stroke="#0f172a" strokeWidth="2"/>
            <circle cx="27" cy="31" r="3" fill="#0f172a"/>
            <circle cx="53" cy="31" r="3" fill="#0f172a"/>
            <circle cx="29" cy="29" r="1" fill="white"/>
            <circle cx="55" cy="29" r="1" fill="white"/>
        </>
    );
    if (type === 'star') return (
        <>
            <text x="28" y="40" textAnchor="middle" fontSize="14">⭐</text>
            <text x="54" y="40" textAnchor="middle" fontSize="14">⭐</text>
        </>
    );
    if (type === 'happy') return (
        <>
            <path d="M20 36 Q28 27 36 36" fill="none" stroke="#0f172a" strokeWidth="2.5" strokeLinecap="round"/>
            <path d="M46 36 Q54 27 62 36" fill="none" stroke="#0f172a" strokeWidth="2.5" strokeLinecap="round"/>
        </>
    );
    if (type === 'sad') return (
        <>
            <circle cx="28" cy="31" r="5" fill="#0f172a"/>
            <circle cx="54" cy="31" r="5" fill="#0f172a"/>
            <circle cx="30" cy="29" r="1.5" fill="white"/>
            <circle cx="56" cy="29" r="1.5" fill="white"/>
        </>
    );
    return (
        <>
            <circle cx="28" cy="31" r="5" fill="#0f172a"/>
            <circle cx="54" cy="31" r="5" fill="#0f172a"/>
            <circle cx="30" cy="29" r="1.5" fill="white"/>
            <circle cx="56" cy="29" r="1.5" fill="white"/>
        </>
    );
}

function Mouth({ type }) {
    if (type === 'big')     return <path d="M22 56 Q41 70 60 56" fill="#0f172a"/>;
    if (type === 'wow')     return <ellipse cx="41" cy="59" rx="10" ry="8" fill="#0f172a"/>;
    if (type === 'frown')   return <path d="M25 63 Q41 53 57 63" fill="none" stroke="#0f172a" strokeWidth="3" strokeLinecap="round"/>;
    if (type === 'straight')return <line x1="28" y1="61" x2="54" y2="61" stroke="#0f172a" strokeWidth="3" strokeLinecap="round"/>;
    if (type === 'worry')   return <path d="M27 63 Q41 59 55 63" fill="none" stroke="#dc2626" strokeWidth="2.5" strokeLinecap="round"/>;
    if (type === 'talk')    return (
        <>
            <path d="M24 58 Q41 68 58 58" fill="#0f172a"/>
            <path d="M29 58 Q41 53 53 58" fill="#ffaaaa"/>
        </>
    );
    return <path d="M25 60 Q41 69 57 60" fill="none" stroke="#0f172a" strokeWidth="3" strokeLinecap="round"/>;
}

export default function ChubbyTutor({ mood = 'idle', message = '', mode = 'learning', size = 100 }) {
    const [doBounce, setDoBounce] = useState(false);
    const cfg = MOODS[mood] || MOODS.idle;

    useEffect(() => {
        if (cfg.bounce) { setDoBounce(true); setTimeout(() => setDoBounce(false), 900); }
    }, [mood]);

    return (
        <div className="flex flex-col items-center gap-2">
            <motion.div
                animate={{
                    y:      doBounce ? [0, -20, 0, -10, 0] : [0, -5, 0],
                    scale:  doBounce ? [1, 1.12, 1] : 1,
                    rotate: mood === 'cheering' ? [-5, 5, -3, 0] : 0,
                }}
                transition={{ duration: doBounce ? 0.7 : 3, repeat: doBounce ? 0 : Infinity, ease: 'easeInOut' }}
            >
                <svg width={size} height={size * 1.1} viewBox="0 0 82 92">
                    <ellipse cx="41" cy="90" rx="22" ry="4" fill="rgba(0,0,0,0.18)"/>
                    <ellipse cx="41" cy="68" rx="24" ry="19" fill={cfg.color}/>
                    {mood === 'cheering' ? (
                        <>
                            <path d="M17 57 Q5 38 9 26" stroke={cfg.color} strokeWidth="9" fill="none" strokeLinecap="round"/>
                            <path d="M65 57 Q77 38 73 26" stroke={cfg.color} strokeWidth="9" fill="none" strokeLinecap="round"/>
                            <circle cx="9"  cy="25" r="6" fill={cfg.color}/>
                            <circle cx="73" cy="25" r="6" fill={cfg.color}/>
                        </>
                    ) : (
                        <>
                            <path d="M17 64 Q7 68 9 76" stroke={cfg.color} strokeWidth="8" fill="none" strokeLinecap="round"/>
                            <path d="M65 64 Q75 68 73 76" stroke={cfg.color} strokeWidth="8" fill="none" strokeLinecap="round"/>
                        </>
                    )}
                    <rect x="27" y="83" width="9" height="10" rx="4" fill={cfg.color}/>
                    <rect x="46" y="83" width="9" height="10" rx="4" fill={cfg.color}/>
                    <circle cx="41" cy="37" r="28" fill={cfg.color}/>
                    <circle cx="16" cy="43" r="8" fill="rgba(255,200,200,0.35)"/>
                    <circle cx="66" cy="43" r="8" fill="rgba(255,200,200,0.35)"/>
                    <circle cx="35" cy="21" r="8" fill="rgba(255,255,255,0.12)"/>
                    <Eyes type={cfg.eye}/>
                    <Mouth type={cfg.mouth}/>
                    <motion.text x="58" y="15" fontSize="16" textAnchor="middle"
                        animate={{ scale:[1,1.2,1], rotate:[0,10,-10,0] }}
                        transition={{ duration:2.5, repeat:Infinity }}>
                        {cfg.emoji}
                    </motion.text>
                </svg>
            </motion.div>

            <AnimatePresence mode="wait">
                {message && (
                    <motion.div
                        key={message.slice(0, 15)}
                        initial={{ opacity:0, y:8, scale:0.9 }}
                        animate={{ opacity:1, y:0,  scale:1 }}
                        exit={{   opacity:0, y:-8, scale:0.9 }}
                        className="max-w-[230px] text-center"
                    >
                        <div
                            className="relative px-3 py-2 rounded-2xl text-sm text-slate-200 leading-snug"
                            style={{ background:`${cfg.color}25`, border:`2px solid ${cfg.color}45` }}
                        >
                            <div className="absolute -top-2.5 left-1/2 -translate-x-1/2 w-0 h-0"
                                style={{
                                    borderLeft:  '7px solid transparent',
                                    borderRight: '7px solid transparent',
                                    borderBottom:`10px solid ${cfg.color}45`,
                                }}/>
                            {message}
                        </div>
                    </motion.div>
                )}
            </AnimatePresence>
        </div>
    );
}
JSXEOF

cat > resources/js/Components/TimerRing.jsx << 'JSXEOF'
import { motion } from 'framer-motion';
import { useEffect, useState, useRef } from 'react';

export default function TimerRing({ duration = 30, onExpire, isPaused = false }) {
    const [left, setLeft] = useState(duration);
    const ref = useRef(null);

    useEffect(() => { setLeft(duration); }, [duration]);

    useEffect(() => {
        if (isPaused || left <= 0) return;
        ref.current = setInterval(() => {
            setLeft(p => {
                if (p <= 1) { onExpire?.(); return 0; }
                return p - 1;
            });
        }, 1000);
        return () => clearInterval(ref.current);
    }, [left, isPaused]);

    const r     = 33;
    const circ  = 2 * Math.PI * r;
    const pct   = left / duration;
    const color = left > 10 ? '#22c55e' : left > 5 ? '#f59e0b' : '#ef4444';

    return (
        <div className="relative flex items-center justify-center w-20 h-20">
            <svg width="80" height="80" viewBox="0 0 80 80">
                <circle cx="40" cy="40" r={r} fill="none" stroke="rgba(255,255,255,0.07)" strokeWidth="5"/>
                <motion.circle cx="40" cy="40" r={r} fill="none" stroke={color} strokeWidth="5"
                    strokeLinecap="round" strokeDasharray={circ}
                    strokeDashoffset={circ * (1 - pct)}
                    transform="rotate(-90 40 40)"
                    style={{ filter:`drop-shadow(0 0 5px ${color})` }}
                    transition={{ duration:0.9, ease:'linear' }}
                />
            </svg>
            <motion.div
                className="absolute font-black text-2xl"
                style={{ color }}
                animate={left <= 5 ? { scale:[1,1.25,1] } : {}}
                transition={{ duration:0.5, repeat:left <= 5 ? Infinity : 0 }}
            >
                {left}
            </motion.div>
        </div>
    );
}
JSXEOF

cat > resources/js/Components/StreakEffect.jsx << 'JSXEOF'
import { motion, AnimatePresence } from 'framer-motion';

const M = {
    3:  { text:'🔥 On Fire!',      color:'#f59e0b' },
    5:  { text:'⚡ Unstoppable!',  color:'#6366f1' },
    7:  { text:'🚀 Beast Mode!',   color:'#8b5cf6' },
    10: { text:'👑 LEGENDARY!!!',  color:'#fbbf24' },
};

export default function StreakEffect({ streak, show }) {
    const m = Object.entries(M).reverse().find(([k]) => streak >= Number(k));

    return (
        <AnimatePresence>
            {show && m && (
                <motion.div
                    className="fixed inset-0 z-50 flex items-center justify-center pointer-events-none"
                    initial={{ opacity:0 }} animate={{ opacity:1 }} exit={{ opacity:0 }}
                >
                    <motion.div className="flex flex-col items-center gap-3"
                        initial={{ scale:0, y:30 }} animate={{ scale:1, y:0 }}
                        exit={{ scale:0.5, y:-50, opacity:0 }}
                        transition={{ type:'spring', stiffness:400, damping:18 }}
                    >
                        <motion.div className="text-7xl"
                            animate={{ rotate:[-12,12,-8,8,0], scale:[0.7,1.3,1] }}
                            transition={{ duration:0.5 }}
                        >
                            {m[1].text.split(' ')[0]}
                        </motion.div>
                        <div className="px-8 py-3 rounded-2xl text-xl font-black backdrop-blur"
                            style={{
                                background:`${m[1].color}22`,
                                border:`3px solid ${m[1].color}`,
                                color: m[1].color,
                                boxShadow:`0 0 40px ${m[1].color}55`,
                            }}
                        >
                            {m[1].text}
                            <div className="text-sm font-semibold opacity-70 mt-1 text-center">{streak}x Streak!</div>
                        </div>
                    </motion.div>
                    {[...Array(10)].map((_, i) => (
                        <motion.div key={i} className="absolute w-3 h-3 rounded-full"
                            style={{ background: m[1].color }}
                            initial={{ x:0, y:0, opacity:1 }}
                            animate={{
                                x: Math.cos((i/10)*Math.PI*2)*140,
                                y: Math.sin((i/10)*Math.PI*2)*140,
                                opacity:0, scale:0,
                            }}
                            transition={{ duration:0.7, ease:'easeOut' }}
                        />
                    ))}
                </motion.div>
            )}
        </AnimatePresence>
    );
}
JSXEOF

cat > resources/js/Pages/Welcome.jsx << 'JSXEOF'
import { motion } from 'framer-motion';
import { Link } from '@inertiajs/react';
import AppLayout from '@/Layouts/AppLayout';

export default function Welcome({ canLogin, canRegister }) {
    return (
        <AppLayout title="Selamat Datang">
            <div className="min-h-screen flex flex-col items-center justify-center p-6 text-center">
                <motion.div
                    initial={{ opacity:0, y:-30 }}
                    animate={{ opacity:1, y:0 }}
                    transition={{ duration:0.6 }}
                >
                    <motion.div
                        className="text-8xl mb-4"
                        animate={{ y:[0,-12,0] }}
                        transition={{ duration:2, repeat:Infinity, ease:'easeInOut' }}
                    >🧠</motion.div>

                    <h1 className="text-5xl font-black text-white mb-2">
                        Chubby<span className="text-indigo-400">Genius</span> AI
                    </h1>
                    <p className="text-slate-400 text-lg mb-1">Belajar lebih seru dengan AI Tutor! 🚀</p>
                    <p className="text-slate-500 text-sm mb-10 max-w-xs mx-auto">
                        Soal otomatis AI · Kelas 1–12 · 12 Mata Pelajaran · Gratis
                    </p>
                </motion.div>

                <motion.div
                    initial={{ opacity:0, y:30 }} animate={{ opacity:1, y:0 }}
                    transition={{ delay:0.3 }}
                    className="flex flex-col gap-3 w-full max-w-xs"
                >
                    {canRegister && (
                        <Link href={route('register')}
                            className="w-full py-4 rounded-2xl font-black text-xl text-white text-center hover:scale-105 transition-transform"
                            style={{ background:'linear-gradient(135deg, #6366f1, #8b5cf6)' }}>
                            🚀 Daftar Gratis!
                        </Link>
                    )}
                    {canLogin && (
                        <Link href={route('login')}
                            className="w-full py-3.5 rounded-2xl font-bold text-indigo-300 text-center border-2 border-indigo-500/30 bg-indigo-500/10 hover:border-indigo-500/60 transition-all">
                            Sudah punya akun → Login
                        </Link>
                    )}
                </motion.div>

                <motion.div
                    initial={{ opacity:0 }} animate={{ opacity:1 }} transition={{ delay:0.6 }}
                    className="mt-10 grid grid-cols-3 gap-3"
                >
                    {[
                        ['🤖','AI Soal','Dibuat otomatis tiap sesi'],
                        ['🔥','Streak',  'Makin susah jika bagus'],
                        ['🏆','Ranking', 'Bersaing dengan pemain lain'],
                    ].map(([e,l,d]) => (
                        <div key={l} className="p-3 rounded-2xl text-center" style={{ background:'rgba(255,255,255,0.04)', border:'1px solid rgba(255,255,255,0.08)' }}>
                            <div className="text-2xl mb-1">{e}</div>
                            <div className="text-white text-xs font-bold">{l}</div>
                            <div className="text-slate-500 text-[10px] mt-0.5">{d}</div>
                        </div>
                    ))}
                </motion.div>
            </div>
        </AppLayout>
    );
}
JSXEOF

cat > resources/js/Pages/Dashboard.jsx << 'JSXEOF'
import { useState } from 'react';
import { router } from '@inertiajs/react';
import { motion, AnimatePresence } from 'framer-motion';
import AppLayout from '@/Layouts/AppLayout';

const GRADES = Array.from({ length:12 }, (_,i) => ({
    id:    `grade_${i+1}`,
    label: `Kelas ${i+1}`,
    emoji: ['🐣','🐥','🌱','🌿','🌲','🌳','🎒','🚀','⚡','🔥','💎','👑'][i],
    color: ['#4ade80','#22d3ee','#818cf8','#c084fc','#fb7185','#f97316',
            '#facc15','#34d399','#60a5fa','#a78bfa','#f472b6','#fbbf24'][i],
}));

const SUBJECTS = [
    { id:'math',       label:'Matematika',       emoji:'🔢', color:'#6366f1' },
    { id:'science',    label:'IPA',              emoji:'🔬', color:'#22c55e' },
    { id:'indonesian', label:'Bahasa Indonesia', emoji:'📚', color:'#f59e0b' },
    { id:'english',    label:'Bahasa Inggris',   emoji:'🌐', color:'#06b6d4' },
    { id:'history',    label:'Sejarah',          emoji:'🏛', color:'#84cc16' },
    { id:'civics',     label:'PKN',              emoji:'🏳', color:'#ef4444' },
    { id:'geography',  label:'Geografi',         emoji:'🌍', color:'#8b5cf6' },
    { id:'biology',    label:'Biologi',          emoji:'🧬', color:'#10b981' },
    { id:'chemistry',  label:'Kimia',            emoji:'⚗',  color:'#f59e0b' },
    { id:'physics',    label:'Fisika',           emoji:'⚛',  color:'#3b82f6' },
    { id:'economics',  label:'Ekonomi',          emoji:'📊', color:'#f97316' },
    { id:'arts',       label:'Seni Budaya',      emoji:'🎨', color:'#ec4899' },
];

export default function Dashboard({ user }) {
    const [step,    setStep]    = useState(1);
    const [grade,   setGrade]   = useState(null);
    const [subject, setSubject] = useState(null);
    const [lang,    setLang]    = useState('id');
    const [mode,    setMode]    = useState('learning');
    const [loading, setLoading] = useState(false);
    const [error,   setError]   = useState('');

    const go = (g, s) => { setGrade(g); setSubject(s); setStep(3); };

    const handleStart = () => {
        setError(''); setLoading(true);
        router.post(route('quiz.start'), { grade, subject, language:lang, mode }, {
            onError: (errs) => { setError(errs.ai || 'Gagal buat soal. Cek API Key.'); setLoading(false); },
        });
    };

    const G = GRADES.find(g => g.id === grade);
    const S = SUBJECTS.find(s => s.id === subject);

    return (
        <AppLayout title="Dashboard">
            <div className="min-h-screen p-4 max-w-lg mx-auto">

                {/* Header */}
                <motion.div initial={{ opacity:0, y:-20 }} animate={{ opacity:1, y:0 }}
                    className="flex items-center gap-3 mb-6 pt-2">
                    <div className="w-12 h-12 rounded-xl flex items-center justify-center text-2xl border-2 flex-shrink-0"
                        style={{ background:`${user.avatar_color}22`, borderColor:user.avatar_color }}>
                        {user.avatar_emoji}
                    </div>
                    <div className="flex-1">
                        <h1 className="text-white font-black text-lg">Halo, {user.name}! 👋</h1>
                        <p className="text-slate-400 text-xs">⭐ {user.total_score.toLocaleString()} poin · 🔥 Streak: {user.best_streak}</p>
                    </div>
                    <a href={route('leaderboard')} className="px-3 py-1.5 rounded-xl text-xs font-bold border border-yellow-500/30 text-yellow-400 bg-yellow-500/10">🏆</a>
                </motion.div>

                {/* Step pills */}
                <div className="flex items-center gap-2 mb-6">
                    {[['1','Kelas'],['2','Mapel'],['3','Mulai']].map(([n, l], i) => (
                        <div key={n} className="flex items-center gap-1.5">
                            <div className={`w-7 h-7 rounded-full flex items-center justify-center text-xs font-bold transition-all ${step > i ? 'bg-indigo-500 text-white' : 'bg-white/10 text-slate-500'}`}>
                                {step > i + 1 ? '✓' : n}
                            </div>
                            <span className={`text-xs hidden sm:block ${step > i ? 'text-white' : 'text-slate-600'}`}>{l}</span>
                            {i < 2 && <div className="flex-1 h-px bg-white/10 w-4"/>}
                        </div>
                    ))}
                </div>

                {error && (
                    <div className="mb-4 p-3 rounded-xl bg-red-500/10 border border-red-500/30 text-red-400 text-sm">
                        ⚠️ {error}
                    </div>
                )}

                <AnimatePresence mode="wait">
                    {/* Step 1: Pilih Kelas */}
                    {step === 1 && (
                        <motion.div key="s1" initial={{ opacity:0, x:40 }} animate={{ opacity:1, x:0 }} exit={{ opacity:0, x:-40 }}>
                            <h2 className="text-white font-black text-lg mb-4">📚 Pilih Kelasmu</h2>
                            <div className="grid grid-cols-4 gap-2.5">
                                {GRADES.map(g => (
                                    <motion.button key={g.id} whileTap={{ scale:0.93 }}
                                        onClick={() => { setGrade(g.id); setStep(2); }}
                                        className="p-3 rounded-2xl flex flex-col items-center gap-1.5 border-2 transition-all"
                                        style={{ background:'rgba(255,255,255,0.04)', borderColor:'rgba(255,255,255,0.1)' }}>
                                        <span className="text-2xl">{g.emoji}</span>
                                        <span className="text-[11px] font-bold text-white">{g.label}</span>
                                    </motion.button>
                                ))}
                            </div>
                        </motion.div>
                    )}

                    {/* Step 2: Pilih Mapel */}
                    {step === 2 && (
                        <motion.div key="s2" initial={{ opacity:0, x:40 }} animate={{ opacity:1, x:0 }} exit={{ opacity:0, x:-40 }}>
                            <div className="flex items-center gap-3 mb-4">
                                <button onClick={() => setStep(1)} className="text-slate-400 text-sm">← Kelas</button>
                                <h2 className="text-white font-black text-lg">🎯 Pilih Mapel {G && <span className="text-indigo-400 text-base">({G.label})</span>}</h2>
                            </div>
                            <div className="grid grid-cols-2 gap-2.5">
                                {SUBJECTS.map(s => (
                                    <motion.button key={s.id} whileTap={{ scale:0.96 }}
                                        onClick={() => go(grade, s.id)}
                                        className="flex items-center gap-3 p-3.5 rounded-xl border-2 text-left transition-all"
                                        style={{ background:'rgba(255,255,255,0.04)', borderColor:'rgba(255,255,255,0.1)' }}>
                                        <span className="text-2xl">{s.emoji}</span>
                                        <span className="text-sm font-semibold text-white">{s.label}</span>
                                    </motion.button>
                                ))}
                            </div>
                        </motion.div>
                    )}

                    {/* Step 3: Konfigurasi */}
                    {step === 3 && (
                        <motion.div key="s3" initial={{ opacity:0, x:40 }} animate={{ opacity:1, x:0 }} exit={{ opacity:0, x:-40 }}>
                            <div className="flex items-center gap-3 mb-5">
                                <button onClick={() => setStep(2)} className="text-slate-400 text-sm">← Mapel</button>
                                <h2 className="text-white font-black text-lg">⚙️ Pengaturan</h2>
                            </div>

                            <div className="flex items-center gap-3 p-4 rounded-2xl mb-5"
                                style={{ background:'rgba(99,102,241,0.15)', border:'2px solid rgba(99,102,241,0.3)' }}>
                                <span className="text-3xl">{S?.emoji}</span>
                                <div>
                                    <div className="text-white font-bold">{S?.label}</div>
                                    <div className="text-slate-400 text-sm">{G?.label}</div>
                                </div>
                                <span className="ml-auto text-3xl">{G?.emoji}</span>
                            </div>

                            <p className="text-slate-400 text-sm font-semibold mb-2">🎮 Mode</p>
                            <div className="grid grid-cols-2 gap-2.5 mb-4">
                                {[
                                    { id:'learning', e:'📖', l:'Belajar', d:'Ada penjelasan AI', c:'#22c55e' },
                                    { id:'exam',     e:'📝', l:'Ujian',   d:'Mode serius!',      c:'#ef4444' },
                                ].map(m => (
                                    <button key={m.id} onClick={() => setMode(m.id)}
                                        className="p-3.5 rounded-xl border-2 text-left transition-all"
                                        style={{ background:mode===m.id?`${m.c}18`:'rgba(255,255,255,0.04)', borderColor:mode===m.id?m.c:'rgba(255,255,255,0.1)' }}>
                                        <div className="text-xl mb-1">{m.e}</div>
                                        <div className="text-white font-bold text-sm">{m.l}</div>
                                        <div className="text-slate-400 text-xs">{m.d}</div>
                                    </button>
                                ))}
                            </div>

                            <p className="text-slate-400 text-sm font-semibold mb-2">🌐 Bahasa</p>
                            <div className="grid grid-cols-2 gap-2.5 mb-6">
                                {[['id','🇮🇩 Indonesia'],['en','🇬🇧 English']].map(([id,l]) => (
                                    <button key={id} onClick={() => setLang(id)}
                                        className="py-3 rounded-xl border-2 font-semibold text-sm transition-all"
                                        style={{ background:lang===id?'rgba(99,102,241,0.2)':'rgba(255,255,255,0.04)', borderColor:lang===id?'#6366f1':'rgba(255,255,255,0.1)', color:lang===id?'white':'#94a3b8' }}>
                                        {l}
                                    </button>
                                ))}
                            </div>

                            <motion.button whileTap={{ scale:0.98 }} onClick={handleStart} disabled={loading}
                                className="w-full py-5 rounded-2xl font-black text-xl text-white relative overflow-hidden"
                                style={{ background:'linear-gradient(135deg, #6366f1, #8b5cf6)' }}>
                                {loading ? (
                                    <span className="flex items-center justify-center gap-3">
                                        <motion.span className="inline-block w-5 h-5 border-2 border-white border-t-transparent rounded-full"
                                            animate={{ rotate:360 }} transition={{ duration:0.8, repeat:Infinity, ease:'linear' }}/>
                                        AI buat soal...
                                    </span>
                                ) : '🚀 MULAI QUIZ!'}
                            </motion.button>
                        </motion.div>
                    )}
                </AnimatePresence>
            </div>
        </AppLayout>
    );
}
JSXEOF

cat > resources/js/Pages/QuizArena.jsx << 'JSXEOF'
import { useState, useEffect, useCallback, useRef } from 'react';
import { router } from '@inertiajs/react';
import { motion, AnimatePresence } from 'framer-motion';
import axios from 'axios';
import ChubbyTutor  from '@/Components/ChubbyTutor';
import TimerRing    from '@/Components/TimerRing';
import StreakEffect from '@/Components/StreakEffect';
import AppLayout    from '@/Layouts/AppLayout';

const OC = { A:'#6366f1', B:'#22c55e', C:'#f59e0b', D:'#ef4444' };

export default function QuizArena({ session, config }) {
    const [qs,         setQs]         = useState(session.questions);
    const [qi,         setQi]         = useState(session.current_q);
    const [score,      setScore]      = useState(session.score);
    const [streak,     setStreak]     = useState(session.streak);
    const [selected,   setSelected]   = useState(null);
    const [result,     setResult]     = useState(null);
    const [mood,       setMood]       = useState(session.mode === 'exam' ? 'focused' : 'idle');
    const [msg,        setMsg]        = useState('');
    const [showStreak, setShowStreak] = useState(false);
    const [timerKey,   setTimerKey]   = useState(0);
    const [busy,       setBusy]       = useState(false);
    const [popup,      setPopup]      = useState(null);
    const tStart = useRef(Date.now());

    const q      = qs[qi];
    const isLast = qi >= qs.length - 1;
    const lang   = session.language;
    const isExam = session.mode === 'exam';

    useEffect(() => {
        if (!isExam) { setMood('happy'); setMsg(lang==='id' ? 'Siap belajar? Ayo! 🧠' : "Let's go! I'm here to help! 🧠"); }
        else         { setMood('focused'); setMsg(lang==='id' ? 'Mode ujian. Fokus ya! 📝' : 'Exam mode. Stay focused! 📝'); }
    }, []);

    const submit = useCallback(async (answer, secs) => {
        if (busy || result) return;
        setBusy(true); setSelected(answer);
        try {
            const { data } = await axios.post(route('quiz.answer', session.token), {
                qi: qi, answer, time_taken: Math.floor(secs),
            });
            setResult(data);
            setScore(data.total_score);
            setStreak(data.new_streak);
            setPopup({ pts: data.earned, bonus: data.time_bonus + data.streak_bonus });
            setTimeout(() => setPopup(null), 1800);
            if (data.new_streak > 0 && data.new_streak % config.streak === 0) {
                setShowStreak(true); setTimeout(() => setShowStreak(false), 1600);
            }
            if (!isExam) {
                if (data.is_correct) {
                    setMood(data.new_streak >= 5 ? 'cheering' : 'happy');
                    setMsg(data.new_streak >= 5
                        ? (lang==='id' ? '🔥 MANTAP! Kamu on fire!' : '🔥 AMAZING! You\'re on fire!')
                        : (lang==='id' ? '✨ Betul! Bagus sekali!' : '✨ Correct! Well done!'));
                } else {
                    setMood('explaining'); setMsg(data.explanation || '');
                }
            } else {
                setMood(data.is_correct ? 'proud' : 'focused');
                setMsg(data.is_correct ? '✓' : (lang==='id' ? 'Review materi ini ya.' : 'Review this topic.'));
            }
        } catch (e) { console.error(e); }
        finally { setBusy(false); }
    }, [qi, session.token, busy, result, isExam, lang, config.streak]);

    const onExpire = useCallback(() => {
        if (!result && !busy) {
            submit('A', config.time);
            setMood(isExam ? 'urgent' : 'sad');
            setMsg(lang==='id' ? '⏰ Waktu habis!' : '⏰ Time\'s up!');
        }
    }, [result, busy, submit, isExam, lang, config.time]);

    const next = useCallback(() => {
        if (isLast) { router.post(route('quiz.finish', session.token)); return; }
        setQi(i => i+1); setSelected(null); setResult(null);
        setMood(isExam ? 'focused' : 'idle'); setMsg('');
        setTimerKey(k => k+1); tStart.current = Date.now();
    }, [isLast, session.token, isExam]);

    if (!q) return null;
    const pct = (qi / qs.length) * 100;

    return (
        <AppLayout title="Quiz Arena">
            <StreakEffect streak={streak} show={showStreak}/>
            <div className="min-h-screen flex flex-col max-w-lg mx-auto p-4">

                {/* Top bar */}
                <div className="flex items-center gap-2 mb-3">
                    <button onClick={() => {
                        if (window.confirm(lang==='id' ? 'Keluar dari quiz?' : 'Quit quiz?')) {
                            axios.post(route('quiz.quit', session.token)).then(() => router.visit(route('dashboard')));
                        }
                    }} className="text-slate-500 hover:text-white w-8 h-8 flex items-center justify-center rounded-lg hover:bg-white/10">✕</button>
                    <div className="flex-1 h-3 rounded-full overflow-hidden bg-white/10">
                        <motion.div className="h-full rounded-full"
                            style={{ background:'linear-gradient(90deg,#6366f1,#8b5cf6)', width:`${pct}%` }}
                            animate={{ width:`${pct}%` }}/>
                    </div>
                    <span className="text-slate-400 text-xs font-mono">{qi+1}/{qs.length}</span>
                </div>

                {/* Stats */}
                <div className="flex items-center justify-between mb-3">
                    <div className="flex items-center gap-2">
                        <motion.div key={score} initial={{ scale:1.3 }} animate={{ scale:1 }}
                            className="px-3 py-1.5 rounded-xl font-black text-white text-sm"
                            style={{ background:'rgba(99,102,241,0.2)', border:'1px solid rgba(99,102,241,0.4)' }}>
                            ⭐ {score.toLocaleString()}
                        </motion.div>
                        {streak > 0 && (
                            <div className="px-2.5 py-1.5 rounded-xl text-sm font-bold"
                                style={{ background:'rgba(245,158,11,0.2)', border:'1px solid rgba(245,158,11,0.4)', color:'#f59e0b' }}>
                                🔥 ×{streak}
                            </div>
                        )}
                    </div>
                    <TimerRing key={timerKey} duration={config.time} onExpire={onExpire} isPaused={!!result}/>
                </div>

                {/* Tutor */}
                <div className="flex justify-center mb-3">
                    <ChubbyTutor mood={mood} message={msg} mode={session.mode} size={80}/>
                </div>

                {/* Points popup */}
                <AnimatePresence>
                    {popup && (
                        <motion.div className="fixed top-1/3 left-1/2 -translate-x-1/2 text-center z-40 pointer-events-none"
                            initial={{ y:0, opacity:1 }} animate={{ y:-70, opacity:0 }} transition={{ duration:1.5 }}>
                            <div className="text-3xl font-black text-yellow-400">+{popup.pts}</div>
                            {popup.bonus > 0 && <div className="text-sm text-orange-300 font-bold">+{popup.bonus} bonus!</div>}
                        </motion.div>
                    )}
                </AnimatePresence>

                {/* Question */}
                <AnimatePresence mode="wait">
                    <motion.div key={qi}
                        initial={{ opacity:0, y:25, scale:0.97 }}
                        animate={{ opacity:1, y:0,  scale:1 }}
                        exit={{   opacity:0, y:-20, scale:0.97 }}
                        className="rounded-3xl p-5 mb-4"
                        style={{ background:'rgba(255,255,255,0.04)', border:'1px solid rgba(255,255,255,0.1)', backdropFilter:'blur(12px)' }}>

                        {q.topic && <div className="text-indigo-400 text-xs font-semibold mb-2 uppercase tracking-wider">📌 {q.topic}</div>}
                        <p className="text-white font-semibold text-base leading-relaxed mb-5">{q.question}</p>

                        <div className="flex flex-col gap-2.5">
                            {Object.entries(q.options).map(([key, text]) => {
                                const isSel = selected === key;
                                const isOk  = result?.correct_answer === key;
                                const isBad = isSel && result && !result.is_correct;
                                let bg = 'rgba(255,255,255,0.04)', border = 'rgba(255,255,255,0.12)', glow = 'none';
                                if (result) {
                                    if (isOk)  { bg='rgba(34,197,94,0.18)'; border='#22c55e'; glow='0 0 15px rgba(34,197,94,0.4)'; }
                                    if (isBad) { bg='rgba(239,68,68,0.18)'; border='#ef4444'; glow='0 0 15px rgba(239,68,68,0.3)'; }
                                } else if (isSel) {
                                    bg=`${OC[key]}25`; border=OC[key];
                                }
                                return (
                                    <motion.button key={key}
                                        whileHover={!result ? { scale:1.02, x:4 } : {}}
                                        whileTap={!result ? { scale:0.97 } : {}}
                                        onClick={() => { if (result||busy) return; submit(key, (Date.now()-tStart.current)/1000); }}
                                        className="flex items-center gap-3 p-3.5 rounded-2xl text-left font-semibold text-sm transition-all"
                                        style={{ background:bg, border:`2px solid ${border}`, boxShadow:glow, color:'white' }}
                                        disabled={!!result||busy}>
                                        <span className="w-8 h-8 rounded-xl flex items-center justify-center text-xs font-black flex-shrink-0" style={{ background:OC[key] }}>{key}</span>
                                        <span className="flex-1">{text}</span>
                                        {result && isOk  && <span className="text-green-400 text-lg">✓</span>}
                                        {result && isBad && <span className="text-red-400 text-lg">✗</span>}
                                    </motion.button>
                                );
                            })}
                        </div>
                    </motion.div>
                </AnimatePresence>

                <AnimatePresence>
                    {result && (
                        <motion.button
                            initial={{ opacity:0, y:15 }} animate={{ opacity:1, y:0 }}
                            whileTap={{ scale:0.97 }} onClick={next}
                            className="w-full py-4 rounded-2xl font-black text-lg text-white"
                            style={{ background:'linear-gradient(135deg,#6366f1,#8b5cf6)' }}>
                            {isLast ? (lang==='id'?'🏆 Lihat Hasil!':'🏆 See Results!') : (lang==='id'?'⚡ Soal Berikutnya →':'⚡ Next →')}
                        </motion.button>
                    )}
                </AnimatePresence>
            </div>
        </AppLayout>
    );
}
JSXEOF

cat > resources/js/Pages/QuizResult.jsx << 'JSXEOF'
import { motion } from 'framer-motion';
import { router } from '@inertiajs/react';
import AppLayout from '@/Layouts/AppLayout';

const MAPEL = {
    math:'Matematika', science:'IPA', indonesian:'B. Indonesia', english:'B. Inggris',
    history:'Sejarah', civics:'PKN', geography:'Geografi', biology:'Biologi',
    chemistry:'Kimia', physics:'Fisika', economics:'Ekonomi', arts:'Seni Budaya',
};

export default function QuizResult({ result }) {
    const pct = result.accuracy;
    const [label, color, msg] =
        pct >= 90 ? ['A','#22c55e','Luar Biasa! 🏆'] :
        pct >= 80 ? ['B','#3b82f6','Bagus! 👏'] :
        pct >= 70 ? ['C','#f59e0b','Cukup! 💪'] :
        pct >= 60 ? ['D','#f97316','Belajar lagi! 📚'] :
        ['E','#ef4444','Ayo semangat! 🔥'];

    return (
        <AppLayout title="Hasil Quiz">
            <div className="min-h-screen flex flex-col items-center justify-center p-4 max-w-sm mx-auto">
                <motion.div initial={{ scale:0, rotate:-180 }} animate={{ scale:1, rotate:0 }}
                    transition={{ type:'spring', stiffness:200, delay:0.2 }} className="text-8xl mb-3">
                    {pct === 100 ? '🏆' : pct >= 70 ? '🎉' : '📚'}
                </motion.div>

                <motion.div initial={{ opacity:0, scale:0.5 }} animate={{ opacity:1, scale:1 }} transition={{ delay:0.4 }}
                    className="text-8xl font-black mb-2" style={{ color, textShadow:`0 0 30px ${color}` }}>
                    {label}
                </motion.div>

                <motion.p initial={{ opacity:0 }} animate={{ opacity:1 }} transition={{ delay:0.5 }}
                    className="text-white font-bold text-xl mb-6">{msg}</motion.p>

                <motion.div initial={{ opacity:0, y:30 }} animate={{ opacity:1, y:0 }} transition={{ delay:0.6 }}
                    className="w-full rounded-3xl p-6 mb-6"
                    style={{ background:'rgba(255,255,255,0.05)', border:'1px solid rgba(255,255,255,0.1)' }}>
                    <div className="grid grid-cols-2 gap-3">
                        {[
                            ['⭐','Skor',    result.score.toLocaleString(), '#fbbf24'],
                            ['🎯','Akurasi', `${result.accuracy}%`,        color    ],
                            ['✅','Benar',   `${result.correct}/${result.total}`, '#22c55e'],
                            ['🔥','Streak',  `×${result.max_streak}`,      '#f59e0b'],
                        ].map(([e,l,v,c]) => (
                            <div key={l} className="text-center p-3 rounded-2xl bg-white/5">
                                <div className="text-2xl mb-1">{e}</div>
                                <div className="font-black text-xl" style={{ color:c }}>{v}</div>
                                <div className="text-slate-400 text-xs">{l}</div>
                            </div>
                        ))}
                    </div>
                    <div className="mt-3 pt-3 border-t border-white/10 flex justify-between text-sm text-slate-400">
                        <span>📚 {MAPEL[result.subject] || result.subject}</span>
                        <span>⏱ {Math.floor(result.time/60)}m {result.time%60}s</span>
                    </div>
                </motion.div>

                <motion.div initial={{ opacity:0 }} animate={{ opacity:1 }} transition={{ delay:0.8 }}
                    className="w-full flex flex-col gap-3">
                    <motion.button whileTap={{ scale:0.97 }} onClick={() => router.visit(route('dashboard'))}
                        className="w-full py-4 rounded-2xl font-black text-lg text-white"
                        style={{ background:'linear-gradient(135deg,#6366f1,#8b5cf6)' }}>
                        🚀 Main Lagi!
                    </motion.button>
                    <button onClick={() => router.visit(route('leaderboard'))}
                        className="w-full py-3.5 rounded-2xl font-bold text-sm border border-yellow-500/30 text-yellow-400 bg-yellow-500/10">
                        🏆 Lihat Leaderboard
                    </button>
                </motion.div>
            </div>
        </AppLayout>
    );
}
JSXEOF

cat > resources/js/Pages/Leaderboard.jsx << 'JSXEOF'
import { useState } from 'react';
import { router } from '@inertiajs/react';
import { motion } from 'framer-motion';
import AppLayout from '@/Layouts/AppLayout';

const MD = { 1:'🥇', 2:'🥈', 3:'🥉' };
const MC = { 1:'#fbbf24', 2:'#94a3b8', 3:'#d97706' };

export default function Leaderboard({ entries, myBest, myRank, period }) {
    const [p, setP] = useState(period);

    const go = (np) => {
        setP(np);
        router.get(route('leaderboard'), { period: np }, { preserveState: true });
    };

    return (
        <AppLayout title="Leaderboard">
            <div className="min-h-screen p-4 max-w-lg mx-auto">
                <motion.div initial={{ opacity:0, y:-20 }} animate={{ opacity:1, y:0 }}
                    className="text-center mb-6 pt-2">
                    <h1 className="text-3xl font-black text-white mb-1">🏆 Leaderboard</h1>
                    <p className="text-slate-400 text-sm">
                        Rankmu: <span className="text-indigo-400 font-bold">#{myRank}</span>
                        {' · '}Best: <span className="text-yellow-400 font-bold">{myBest.toLocaleString()}</span>
                    </p>
                </motion.div>

                <div className="flex gap-2 mb-5 overflow-x-auto pb-1">
                    {[['today','Hari Ini'],['week','Minggu'],['month','Bulan'],['all','Semua']].map(([id,l]) => (
                        <button key={id} onClick={() => go(id)}
                            className="px-4 py-2 rounded-xl text-sm font-semibold whitespace-nowrap border-2 transition-all"
                            style={{ background:p===id?'rgba(99,102,241,0.25)':'rgba(255,255,255,0.04)', borderColor:p===id?'#6366f1':'rgba(255,255,255,0.1)', color:p===id?'white':'#94a3b8' }}>
                            {l}
                        </button>
                    ))}
                </div>

                {/* Top 3 Podium */}
                {entries.length >= 3 && (
                    <div className="flex items-end justify-center gap-2 mb-6 h-44">
                        {[entries[1], entries[0], entries[2]].map((e, pi) => {
                            const rank = [2,1,3][pi];
                            const h    = [115,150,90][pi];
                            return e ? (
                                <motion.div key={e.rank}
                                    initial={{ opacity:0, y:40 }} animate={{ opacity:1, y:0 }}
                                    transition={{ delay:rank===1?0.1:rank===2?0.2:0.15 }}
                                    className="flex flex-col items-center flex-1">
                                    <div className="w-11 h-11 rounded-full flex items-center justify-center text-xl mb-1 border-2"
                                        style={{ background:`${e.color}30`, borderColor:MC[rank], boxShadow:`0 0 12px ${MC[rank]}66` }}>
                                        {e.emoji}
                                    </div>
                                    <div className="text-white text-xs font-bold text-center truncate w-full px-1 mb-0.5">{e.name}</div>
                                    <div className="font-black text-sm text-yellow-400 mb-1">{e.score.toLocaleString()}</div>
                                    <div className="w-full rounded-t-2xl flex items-center justify-center text-2xl font-black"
                                        style={{ height:h, background:`${MC[rank]}20`, border:`2px solid ${MC[rank]}55` }}>
                                        {MD[rank]}
                                    </div>
                                </motion.div>
                            ) : null;
                        })}
                    </div>
                )}

                <div className="space-y-2">
                    {entries.map((e, i) => (
                        <motion.div key={i}
                            initial={{ opacity:0, x:-15 }} animate={{ opacity:1, x:0 }}
                            transition={{ delay:i*0.03 }}
                            className="flex items-center gap-3 p-3.5 rounded-2xl border transition-all"
                            style={{ background:e.is_me?'rgba(99,102,241,0.15)':'rgba(255,255,255,0.03)', borderColor:e.is_me?'#6366f1':'rgba(255,255,255,0.07)' }}>
                            <div className="w-9 text-center font-black text-base flex-shrink-0" style={{ color:MC[e.rank]||'#475569' }}>
                                {e.rank <= 3 ? MD[e.rank] : `#${e.rank}`}
                            </div>
                            <div className="w-9 h-9 rounded-full flex items-center justify-center text-lg flex-shrink-0"
                                style={{ background:`${e.color}25`, border:`2px solid ${e.color}` }}>
                                {e.emoji}
                            </div>
                            <div className="flex-1 min-w-0">
                                <div className="text-white text-sm font-bold truncate">
                                    {e.name}{e.is_me && <span className="text-indigo-400 text-xs ml-1 font-normal">(Kamu)</span>}
                                </div>
                                <div className="text-slate-500 text-xs">🔥 {e.max_streak}x · ✓ {e.accuracy}% · {e.date}</div>
                            </div>
                            <div className="text-yellow-400 font-black text-sm flex-shrink-0">{e.score.toLocaleString()}</div>
                        </motion.div>
                    ))}
                    {entries.length === 0 && (
                        <div className="text-center py-12 text-slate-500">
                            <div className="text-4xl mb-3">🏆</div>
                            <p className="text-sm">Belum ada data. Jadilah yang pertama!</p>
                        </div>
                    )}
                </div>

                <button onClick={() => router.visit(route('dashboard'))}
                    className="w-full mt-6 py-4 rounded-2xl font-black text-white"
                    style={{ background:'linear-gradient(135deg,#6366f1,#8b5cf6)' }}>
                    🚀 Main Lagi!
                </button>
            </div>
        </AppLayout>
    );
}
JSXEOF

ok "Semua file React selesai ditulis"

# ══════════════════════════════════════════════
# STEP 7 — SETUP DATABASE & ENV
# ══════════════════════════════════════════════
step "7/8  Setup Database & Environment"

# Setup .env
if [ ! -f ".env" ]; then cp .env.example .env; fi

# Generate app key
$PHP_CMD artisan key:generate --force

# SQLite (tidak perlu MySQL di Codespaces)
touch database/database.sqlite

# Update .env pakai Python (lebih reliable dari sed)
python3 << PYEOF
import re

with open('.env', 'r') as f:
    content = f.read()

# Hapus baris DB_ lama
lines = content.split('\n')
lines = [l for l in lines if not l.startswith('DB_') ]
content = '\n'.join(lines)

# Tambah DB_ baru
import os
db_path = os.path.abspath('database/database.sqlite')
content += f'\n\nDB_CONNECTION=sqlite\nDB_DATABASE={db_path}\n'

# Tambah AI settings jika belum ada
if 'AI_PROVIDER' not in content:
    content += '''
# === AI SETTINGS ===
# Ganti ISI_KEY_DISINI dengan key aslimu
AI_PROVIDER=gemini
GEMINI_API_KEY=ISI_KEY_DISINI
OPENAI_API_KEY=

# === QUIZ SETTINGS ===
QUIZ_QUESTIONS=10
QUIZ_TIME=30
QUIZ_STREAK=3
'''

with open('.env', 'w') as f:
    f.write(content)

print("   .env berhasil diupdate")
PYEOF

# Migrate
$PHP_CMD artisan migrate --force
ok "Database siap"

# ══════════════════════════════════════════════
# STEP 8 — BUILD FRONTEND
# ══════════════════════════════════════════════
step "8/8  Build Frontend"

npm run build

if [ $? -eq 0 ]; then
    ok "Frontend berhasil di-build"
else
    warn "Build error. Coba: npm install && npm run build"
fi

# Clear cache
$PHP_CMD artisan config:clear 2>/dev/null
$PHP_CMD artisan route:clear  2>/dev/null
$PHP_CMD artisan view:clear   2>/dev/null

# ══════════════════════════════════════════════
# SELESAI!
# ══════════════════════════════════════════════
echo ""
echo "╔══════════════════════════════════════════════════════╗"
echo "║                                                      ║"
echo "║   ✅  SETUP SELESAI!                                  ║"
echo "║                                                      ║"
echo "║   LANGKAH SELANJUTNYA:                               ║"
echo "║                                                      ║"
echo "║   1. Isi API Key di file .env                        ║"
echo "║      Cari baris: GEMINI_API_KEY=ISI_KEY_DISINI       ║"
echo "║      Ganti ISI_KEY_DISINI dengan key aslimu          ║"
echo "║                                                      ║"
echo "║   2. Jalankan server:                                ║"
echo "║      php artisan serve --host=0.0.0.0 --port=8000   ║"
echo "║                                                      ║"
echo "║   3. Klik tab PORTS di bawah → port 8000            ║"
echo "║      Klik globe icon untuk buka di browser           ║"
echo "║                                                      ║"
echo "╚══════════════════════════════════════════════════════╝"
echo ""
echo "📌 Cara dapat API Key Gemini (gratis):"
echo "   1. Buka: aistudio.google.com"
echo "   2. Login Google → Get API Key → Create API Key"
echo "   3. Copy key → paste di .env"
echo ""
