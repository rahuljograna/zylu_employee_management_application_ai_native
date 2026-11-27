<?php

namespace App\Models;

use Carbon\CarbonImmutable;
use Illuminate\Database\Eloquent\Attributes\Scope;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Casts\Attribute;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

/**
 * @property int $id
 * @property string $employee_code
 * @property string $first_name
 * @property string $last_name
 * @property string $email
 * @property string|null $phone
 * @property string $department
 * @property string $designation
 * @property CarbonImmutable $joined_on
 * @property string $status
 * @property-read string $full_name
 * @property-read float $years_of_service
 * @property-read bool $is_long_tenure
 * @property-read bool $is_highlighted
 */
class Employee extends Model
{
    /** @use HasFactory<\Database\Factories\EmployeeFactory> */
    use HasFactory;

    public const STATUS_ACTIVE = 'active';

    public const STATUS_INACTIVE = 'inactive';

    public const STATUSES = [self::STATUS_ACTIVE, self::STATUS_INACTIVE];

    public const DEPARTMENTS = [
        'Customer Success',
        'Design',
        'Engineering',
        'Finance',
        'Human Resources',
        'Marketing',
        'Operations',
        'Product',
        'Sales',
    ];

    /** Completed years of service after which an active employee is recognised. */
    public const LONG_TENURE_YEARS = 5;

    protected $fillable = [
        'first_name',
        'last_name',
        'email',
        'phone',
        'department',
        'designation',
        'joined_on',
        'status',
    ];

    /**
     * Employee codes are always server-generated; mass assignment is intentionally
     * excluded so a client can never overwrite the identifier.
     */
    protected function casts(): array
    {
        return [
            'joined_on' => 'date:Y-m-d',
        ];
    }

    protected $appends = [
        'full_name',
        'years_of_service',
        'is_long_tenure',
        'is_highlighted',
    ];

    protected static function booted(): void
    {
        static::creating(function (Employee $employee): void {
            if (blank($employee->employee_code)) {
                $employee->employee_code = static::nextEmployeeCode();
            }
        });
    }

    /**
     * Sequential human-readable code, e.g. ZYL-0001.
     *
     * The unique index on employee_code is the final guard against the tiny race
     * between two concurrent inserts computing the same next number.
     */
    public static function nextEmployeeCode(): string
    {
        $highest = static::query()
            ->pluck('employee_code')
            ->map(fn (string $code): int => (int) preg_replace('/\D+/', '', $code))
            ->max() ?? 0;

        return 'ZYL-'.str_pad((string) ($highest + 1), 4, '0', STR_PAD_LEFT);
    }

    protected function fullName(): Attribute
    {
        return Attribute::get(
            fn (): string => trim((string) preg_replace('/\s+/', ' ', "{$this->first_name} {$this->last_name}"))
        );
    }

    /**
     * Display value only: calendar days divided by an average year, one decimal.
     */
    protected function yearsOfService(): Attribute
    {
        return Attribute::get(function (): float {
            $days = abs($this->joined_on->startOfDay()->diffInDays(CarbonImmutable::today()));

            return round($days / 365.25, 1);
        });
    }

    /**
     * "More than five years" means the fifth anniversary has already passed.
     * An employee who completes exactly five years today is not long-tenure yet.
     */
    protected function isLongTenure(): Attribute
    {
        return Attribute::get(
            fn (): bool => $this->joined_on->lt(static::longTenureCutoff())
        );
    }

    /**
     * Active AND long-tenure. This is the single definition used by the API,
     * the UI (via the JSON flag), and the aggregate stats.
     */
    protected function isHighlighted(): Attribute
    {
        return Attribute::get(
            fn (): bool => $this->status === self::STATUS_ACTIVE && $this->is_long_tenure
        );
    }

    /**
     * Employees who joined strictly before this date have more than five
     * completed years of service. Kept as one place so the SQL scope and the
     * per-model accessor can never drift apart.
     */
    public static function longTenureCutoff(): CarbonImmutable
    {
        return CarbonImmutable::today()->subYears(self::LONG_TENURE_YEARS);
    }

    #[Scope]
    protected function longTenure(Builder $query): void
    {
        $query->whereDate('joined_on', '<', static::longTenureCutoff()->toDateString());
    }

    #[Scope]
    protected function highlighted(Builder $query): void
    {
        $query->where('status', self::STATUS_ACTIVE)->longTenure();
    }

    #[Scope]
    protected function search(Builder $query, ?string $term): void
    {
        $term = trim((string) $term);

        if ($term === '') {
            return;
        }

        $like = '%'.str_replace(['\\', '%', '_'], ['\\\\', '\\%', '\\_'], $term).'%';

        $query->where(function (Builder $query) use ($like): void {
            $query->where('first_name', 'like', $like)
                ->orWhere('last_name', 'like', $like)
                ->orWhere('email', 'like', $like)
                ->orWhere('employee_code', 'like', $like)
                ->orWhere('department', 'like', $like)
                ->orWhere('designation', 'like', $like);
        });
    }
}
