<?php

namespace Database\Factories;

use App\Models\Employee;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Employee>
 */
class EmployeeFactory extends Factory
{
    public function definition(): array
    {
        return [
            'first_name' => fake()->firstName(),
            'last_name' => fake()->lastName(),
            'email' => fake()->unique()->safeEmail(),
            'phone' => '+91 '.fake()->numerify('9#### #####'),
            'department' => fake()->randomElement(Employee::DEPARTMENTS),
            'designation' => fake()->randomElement([
                'Software Engineer',
                'Senior Software Engineer',
                'Product Manager',
                'Designer',
                'Account Executive',
                'Operations Analyst',
            ]),
            'joined_on' => fake()->dateTimeBetween('-12 years', '-1 month')->format('Y-m-d'),
            'status' => Employee::STATUS_ACTIVE,
        ];
    }

    public function inactive(): static
    {
        return $this->state(fn (): array => ['status' => Employee::STATUS_INACTIVE]);
    }

    public function joinedOn(string $date): static
    {
        return $this->state(fn (): array => ['joined_on' => $date]);
    }
}
