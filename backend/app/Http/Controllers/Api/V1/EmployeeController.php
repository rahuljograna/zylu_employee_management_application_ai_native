<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\StoreEmployeeRequest;
use App\Http\Requests\UpdateEmployeeRequest;
use App\Http\Resources\EmployeeResource;
use App\Models\Employee;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Validation\Rule;

class EmployeeController extends Controller
{
    /**
     * GET /api/v1/employees
     */
    public function index(Request $request): JsonResponse
    {
        $filters = $request->validate([
            'search' => ['nullable', 'string', 'max:100'],
            'status' => ['nullable', Rule::in(Employee::STATUSES)],
            'department' => ['nullable', Rule::in(Employee::DEPARTMENTS)],
            'highlighted' => ['nullable', Rule::in(['true', 'false', '1', '0'])],
            'sort' => ['nullable', Rule::in(['name', 'joined_on', 'years', 'department'])],
            'direction' => ['nullable', Rule::in(['asc', 'desc'])],
        ]);

        $direction = ($filters['direction'] ?? 'asc') === 'desc' ? 'desc' : 'asc';

        $query = Employee::query()
            ->search($filters['search'] ?? null)
            ->when($filters['status'] ?? null, fn ($query, $status) => $query->where('status', $status))
            ->when($filters['department'] ?? null, fn ($query, $department) => $query->where('department', $department))
            ->when($request->boolean('highlighted'), fn ($query) => $query->highlighted());

        $this->applySort($query, $filters['sort'] ?? 'name', $direction);

        $employees = $query->get();

        return response()->json([
            'data' => EmployeeResource::collection($employees)->resolve(),
            'meta' => [
                'total' => $employees->count(),
                'stats' => $this->stats(),
                'departments' => Employee::DEPARTMENTS,
            ],
        ]);
    }

    /**
     * GET /api/v1/employees/{employee}
     */
    public function show(Employee $employee): EmployeeResource
    {
        return new EmployeeResource($employee);
    }

    /**
     * POST /api/v1/employees
     */
    public function store(StoreEmployeeRequest $request): JsonResponse
    {
        $employee = Employee::create($request->validated());

        return (new EmployeeResource($employee))
            ->response()
            ->setStatusCode(Response::HTTP_CREATED)
            ->header('Location', route('employees.show', $employee));
    }

    /**
     * PUT/PATCH /api/v1/employees/{employee}
     */
    public function update(UpdateEmployeeRequest $request, Employee $employee): EmployeeResource
    {
        $employee->update($request->validated());

        return new EmployeeResource($employee->refresh());
    }

    /**
     * DELETE /api/v1/employees/{employee}
     */
    public function destroy(Employee $employee): Response
    {
        $employee->delete();

        return response()->noContent();
    }

    /**
     * Aggregate counts for the dashboard cards. Deliberately unfiltered so the
     * summary does not change while the user narrows the list.
     *
     * @return array{total: int, active: int, inactive: int, highlighted: int}
     */
    private function stats(): array
    {
        return [
            'total' => Employee::count(),
            'active' => Employee::where('status', Employee::STATUS_ACTIVE)->count(),
            'inactive' => Employee::where('status', Employee::STATUS_INACTIVE)->count(),
            'highlighted' => Employee::highlighted()->count(),
        ];
    }

    private function applySort($query, string $sort, string $direction): void
    {
        match ($sort) {
            'joined_on' => $query->orderBy('joined_on', $direction)->orderBy('last_name'),
            // More years of service == earlier joining date, hence the inversion.
            'years' => $query->orderBy('joined_on', $direction === 'asc' ? 'desc' : 'asc'),
            'department' => $query->orderBy('department', $direction)->orderBy('last_name'),
            default => $query->orderBy('last_name', $direction)->orderBy('first_name', $direction),
        };
    }
}
