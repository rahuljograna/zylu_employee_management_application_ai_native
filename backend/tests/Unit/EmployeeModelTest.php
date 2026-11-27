<?php

namespace Tests\Unit;

use App\Models\Employee;
use Carbon\CarbonImmutable;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class EmployeeModelTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        CarbonImmutable::setTestNow('2026-06-15 10:00:00');
    }

    protected function tearDown(): void
    {
        CarbonImmutable::setTestNow();

        parent::tearDown();
    }

    public function test_highlight_requires_active_status_and_more_than_five_years(): void
    {
        $this->assertTrue($this->employee('2021-06-14', 'active')->is_highlighted);
        $this->assertFalse($this->employee('2021-06-15', 'active')->is_highlighted);
        $this->assertFalse($this->employee('2021-06-16', 'active')->is_highlighted);
        $this->assertFalse($this->employee('2010-01-01', 'inactive')->is_highlighted);
        $this->assertTrue($this->employee('2010-01-01', 'active')->is_highlighted);
    }

    public function test_long_tenure_is_independent_of_status(): void
    {
        $veteran = $this->employee('2010-01-01', 'inactive');

        $this->assertTrue($veteran->is_long_tenure);
        $this->assertFalse($veteran->is_highlighted);
    }

    public function test_years_of_service_is_rounded_to_one_decimal(): void
    {
        $employee = $this->employee('2016-06-15', 'active');

        $this->assertSame(10.0, $employee->years_of_service);

        $employee = $this->employee('2024-06-15', 'active');
        $this->assertSame(2.0, $employee->years_of_service);
    }

    public function test_full_name_is_trimmed(): void
    {
        $employee = $this->employee('2020-01-01', 'active', ['first_name' => '  Rahul ', 'last_name' => 'Jograna  ']);

        $this->assertSame('Rahul Jograna', $employee->full_name);
    }

    public function test_employee_codes_increment_sequentially(): void
    {
        $first = $this->employee('2020-01-01', 'active');
        $second = $this->employee('2020-01-01', 'active');

        $this->assertSame('ZYL-0001', $first->employee_code);
        $this->assertSame('ZYL-0002', $second->employee_code);
    }

    public function test_cutoff_is_five_calendar_years_ago(): void
    {
        $this->assertSame('2021-06-15', Employee::longTenureCutoff()->toDateString());
    }

    /**
     * @param  array<string, mixed>  $overrides
     */
    private function employee(string $joinedOn, string $status, array $overrides = []): Employee
    {
        return Employee::factory()->create(array_merge([
            'joined_on' => $joinedOn,
            'status' => $status,
        ], $overrides));
    }
}
