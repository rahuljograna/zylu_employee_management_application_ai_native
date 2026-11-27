<?php

namespace Tests\Feature;

use App\Models\Employee;
use Carbon\CarbonImmutable;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class EmployeeApiTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        // Freeze "today" so the five-year boundaries are deterministic.
        CarbonImmutable::setTestNow('2026-06-15 10:00:00');
    }

    protected function tearDown(): void
    {
        CarbonImmutable::setTestNow();

        parent::tearDown();
    }

    private function validPayload(array $overrides = []): array
    {
        return array_merge([
            'first_name' => 'Rahul',
            'last_name' => 'Jograna',
            'email' => 'rahul.jograna@zylu.com',
            'phone' => '+91 90000 11111',
            'department' => 'Engineering',
            'designation' => 'Full-Stack Engineer',
            'joined_on' => '2022-01-01',
            'status' => 'active',
        ], $overrides);
    }

    public function test_index_returns_every_employee_with_derived_fields(): void
    {
        Employee::factory()->count(3)->create();

        $response = $this->getJson('/api/v1/employees');

        $response->assertOk()
            ->assertJsonCount(3, 'data')
            ->assertJsonPath('meta.total', 3)
            ->assertJsonPath('meta.stats.total', 3)
            ->assertJsonPath('meta.departments', Employee::DEPARTMENTS)
            ->assertJsonStructure([
                'data' => [[
                    'id', 'employee_code', 'first_name', 'last_name', 'full_name',
                    'email', 'phone', 'department', 'designation', 'joined_on',
                    'status', 'years_of_service', 'is_long_tenure', 'is_highlighted',
                ]],
                'meta' => ['total', 'stats' => ['total', 'active', 'inactive', 'highlighted'], 'departments'],
            ]);
    }

    public function test_highlight_rule_boundaries(): void
    {
        Employee::factory()->create(['email' => 'exactly-five@zylu.com', 'joined_on' => '2021-06-15', 'status' => 'active']);
        Employee::factory()->create(['email' => 'over-five@zylu.com', 'joined_on' => '2021-06-14', 'status' => 'active']);
        Employee::factory()->create(['email' => 'under-five@zylu.com', 'joined_on' => '2021-06-16', 'status' => 'active']);
        Employee::factory()->create(['email' => 'inactive-veteran@zylu.com', 'joined_on' => '2010-01-01', 'status' => 'inactive']);
        Employee::factory()->create(['email' => 'active-veteran@zylu.com', 'joined_on' => '2010-01-01', 'status' => 'active']);

        $employees = collect($this->getJson('/api/v1/employees')->json('data'))->keyBy('email');

        $this->assertFalse($employees['exactly-five@zylu.com']['is_long_tenure'], 'Exactly five years is not more than five years.');
        $this->assertFalse($employees['exactly-five@zylu.com']['is_highlighted']);

        $this->assertTrue($employees['over-five@zylu.com']['is_highlighted'], 'Five years and one day is highlighted.');
        $this->assertTrue($employees['over-five@zylu.com']['is_long_tenure']);

        $this->assertFalse($employees['under-five@zylu.com']['is_highlighted']);

        $this->assertTrue($employees['inactive-veteran@zylu.com']['is_long_tenure']);
        $this->assertFalse($employees['inactive-veteran@zylu.com']['is_highlighted'], 'Inactive employees are never highlighted.');

        $this->assertTrue($employees['active-veteran@zylu.com']['is_highlighted']);
    }

    public function test_stats_ignore_active_filters(): void
    {
        Employee::factory()->create(['joined_on' => '2010-01-01', 'status' => 'active']);
        Employee::factory()->create(['joined_on' => '2010-01-01', 'status' => 'inactive']);
        Employee::factory()->create(['joined_on' => '2024-01-01', 'status' => 'active']);

        $this->getJson('/api/v1/employees?status=inactive')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('meta.stats.total', 3)
            ->assertJsonPath('meta.stats.active', 2)
            ->assertJsonPath('meta.stats.inactive', 1)
            ->assertJsonPath('meta.stats.highlighted', 1);
    }

    public function test_index_supports_search_status_department_and_highlight_filters(): void
    {
        Employee::factory()->create([
            'first_name' => 'Ananya', 'last_name' => 'Sharma',
            'email' => 'ananya@zylu.com', 'department' => 'Engineering',
            'joined_on' => '2015-01-01', 'status' => 'active',
        ]);
        Employee::factory()->create([
            'first_name' => 'Sneha', 'last_name' => 'Patel',
            'email' => 'sneha@zylu.com', 'department' => 'Human Resources',
            'joined_on' => '2015-01-01', 'status' => 'inactive',
        ]);

        $this->getJson('/api/v1/employees?search=ananya')->assertOk()->assertJsonCount(1, 'data');
        $this->getJson('/api/v1/employees?search=engineering')->assertOk()->assertJsonCount(1, 'data');
        $this->getJson('/api/v1/employees?search=nobody')->assertOk()->assertJsonCount(0, 'data');
        $this->getJson('/api/v1/employees?status=inactive')->assertOk()->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.email', 'sneha@zylu.com');
        $this->getJson('/api/v1/employees?department=Engineering')->assertOk()->assertJsonCount(1, 'data');
        $this->getJson('/api/v1/employees?highlighted=true')->assertOk()->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.email', 'ananya@zylu.com');
    }

    public function test_index_sorts_by_name_and_tenure(): void
    {
        Employee::factory()->create(['first_name' => 'Zara', 'last_name' => 'Ali', 'email' => 'zara@zylu.com', 'joined_on' => '2019-01-01']);
        Employee::factory()->create(['first_name' => 'Aarav', 'last_name' => 'Zope', 'email' => 'aarav@zylu.com', 'joined_on' => '2012-01-01']);

        $this->getJson('/api/v1/employees?sort=name')
            ->assertJsonPath('data.0.email', 'zara@zylu.com');

        $this->getJson('/api/v1/employees?sort=years')
            ->assertJsonPath('data.0.email', 'zara@zylu.com');

        $this->getJson('/api/v1/employees?sort=years&direction=desc')
            ->assertJsonPath('data.0.email', 'aarav@zylu.com');
    }

    public function test_store_creates_employee_with_generated_code(): void
    {
        $response = $this->postJson('/api/v1/employees', $this->validPayload());

        $response->assertCreated()
            ->assertJsonPath('data.employee_code', 'ZYL-0001')
            ->assertJsonPath('data.full_name', 'Rahul Jograna')
            ->assertJsonPath('data.is_highlighted', false)
            ->assertHeader('Location');

        $this->assertDatabaseHas('employees', [
            'email' => 'rahul.jograna@zylu.com',
            'employee_code' => 'ZYL-0001',
        ]);
    }

    public function test_store_ignores_client_supplied_employee_code(): void
    {
        $response = $this->postJson('/api/v1/employees', $this->validPayload([
            'employee_code' => 'HACK-9999',
        ]));

        $response->assertCreated()->assertJsonPath('data.employee_code', 'ZYL-0001');
    }

    public function test_store_validates_input(): void
    {
        $this->postJson('/api/v1/employees', [])
            ->assertUnprocessable()
            ->assertJsonValidationErrors([
                'first_name', 'last_name', 'email', 'department', 'designation', 'joined_on', 'status',
            ]);

        $this->postJson('/api/v1/employees', $this->validPayload(['joined_on' => '2099-01-01']))
            ->assertUnprocessable()
            ->assertJsonValidationErrors('joined_on');

        $this->postJson('/api/v1/employees', $this->validPayload(['status' => 'retired']))
            ->assertUnprocessable()
            ->assertJsonValidationErrors('status');

        $this->postJson('/api/v1/employees', $this->validPayload(['department' => 'Magic']))
            ->assertUnprocessable()
            ->assertJsonValidationErrors('department');

        $this->postJson('/api/v1/employees', $this->validPayload(['phone' => 'call-me']))
            ->assertUnprocessable()
            ->assertJsonValidationErrors('phone');
    }

    public function test_store_rejects_duplicate_email(): void
    {
        Employee::factory()->create(['email' => 'taken@zylu.com']);

        $this->postJson('/api/v1/employees', $this->validPayload(['email' => 'taken@zylu.com']))
            ->assertUnprocessable()
            ->assertJsonValidationErrors('email');
    }

    public function test_update_changes_record_and_allows_own_email(): void
    {
        $employee = Employee::factory()->create([
            'email' => 'rahul@zylu.com', 'designation' => 'Engineer', 'joined_on' => '2019-01-01',
        ]);

        $this->putJson("/api/v1/employees/{$employee->id}", $this->validPayload([
            'email' => 'rahul@zylu.com',
            'designation' => 'Senior Engineer',
            'joined_on' => '2019-01-01',
        ]))
            ->assertOk()
            ->assertJsonPath('data.designation', 'Senior Engineer')
            ->assertJsonPath('data.is_highlighted', true);

        $this->assertDatabaseHas('employees', [
            'id' => $employee->id,
            'designation' => 'Senior Engineer',
        ]);
    }

    public function test_update_rejects_email_used_by_another_employee(): void
    {
        Employee::factory()->create(['email' => 'other@zylu.com']);
        $employee = Employee::factory()->create(['email' => 'mine@zylu.com']);

        $this->putJson("/api/v1/employees/{$employee->id}", $this->validPayload(['email' => 'other@zylu.com']))
            ->assertUnprocessable()
            ->assertJsonValidationErrors('email');
    }

    public function test_show_returns_single_employee(): void
    {
        $employee = Employee::factory()->create();

        $this->getJson("/api/v1/employees/{$employee->id}")
            ->assertOk()
            ->assertJsonPath('data.id', $employee->id);
    }

    public function test_destroy_removes_employee(): void
    {
        $employee = Employee::factory()->create();

        $this->deleteJson("/api/v1/employees/{$employee->id}")->assertNoContent();

        $this->assertDatabaseMissing('employees', ['id' => $employee->id]);
    }

    public function test_missing_employee_returns_404_with_message(): void
    {
        $this->getJson('/api/v1/employees/999')
            ->assertNotFound()
            ->assertJsonPath('message', 'Employee not found.');
    }

    public function test_invalid_query_parameters_are_rejected(): void
    {
        $this->getJson('/api/v1/employees?status=retired')
            ->assertUnprocessable()
            ->assertJsonValidationErrors('status');

        $this->getJson('/api/v1/employees?sort=salary')
            ->assertUnprocessable()
            ->assertJsonValidationErrors('sort');
    }
}
