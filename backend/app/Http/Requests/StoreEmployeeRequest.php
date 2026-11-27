<?php

namespace App\Http\Requests;

use App\Models\Employee;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StoreEmployeeRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    protected function prepareForValidation(): void
    {
        $this->merge([
            'email' => is_string($this->email) ? strtolower(trim($this->email)) : $this->email,
            'phone' => is_string($this->phone) ? trim($this->phone) : $this->phone,
        ]);
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'first_name' => ['required', 'string', 'max:60'],
            'last_name' => ['required', 'string', 'max:60'],
            'email' => ['required', 'string', 'email', 'max:190', Rule::unique('employees', 'email')],
            'phone' => ['nullable', 'string', 'max:24', 'regex:/^[0-9+()\-\s]*$/'],
            'department' => ['required', 'string', Rule::in(Employee::DEPARTMENTS)],
            'designation' => ['required', 'string', 'max:80'],
            'joined_on' => ['required', 'date', 'before_or_equal:today'],
            'status' => ['required', 'string', Rule::in(Employee::STATUSES)],
        ];
    }

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            'joined_on.before_or_equal' => 'The joining date cannot be in the future.',
            'phone.regex' => 'The phone number may only contain digits, spaces, +, -, and parentheses.',
        ];
    }
}
