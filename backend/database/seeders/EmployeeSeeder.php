<?php

namespace Database\Seeders;

use App\Models\Employee;
use Carbon\CarbonImmutable;
use Illuminate\Database\Seeder;

class EmployeeSeeder extends Seeder
{
    /**
     * Seed data is date-relative on purpose: the boundary cases stay boundary
     * cases no matter when a reviewer runs the seeder.
     */
    public function run(): void
    {
        $today = CarbonImmutable::today();

        $employees = [
            [
                'first_name' => 'Ananya', 'last_name' => 'Sharma',
                'email' => 'ananya.sharma@zylu.com', 'phone' => '+91 98765 43210',
                'department' => 'Engineering', 'designation' => 'Staff Engineer',
                'joined_on' => $today->subYears(10)->subMonths(2), 'status' => 'active',
            ],
            [
                'first_name' => 'Vikram', 'last_name' => 'Mehta',
                'email' => 'vikram.mehta@zylu.com', 'phone' => '+91 98200 11223',
                'department' => 'Engineering', 'designation' => 'Engineering Manager',
                'joined_on' => $today->subYears(8)->subMonths(5), 'status' => 'active',
            ],
            [
                'first_name' => 'Priya', 'last_name' => 'Nair',
                'email' => 'priya.nair@zylu.com', 'phone' => '+91 99870 33445',
                'department' => 'Product', 'designation' => 'Senior Product Manager',
                'joined_on' => $today->subYears(6)->subMonths(1), 'status' => 'active',
            ],
            // Boundary: five years and one day — highlighted.
            [
                'first_name' => 'Arjun', 'last_name' => 'Desai',
                'email' => 'arjun.desai@zylu.com', 'phone' => '+91 90000 55667',
                'department' => 'Sales', 'designation' => 'Account Executive',
                'joined_on' => $today->subYears(5)->subDay(), 'status' => 'active',
            ],
            // Boundary: exactly five years today — NOT highlighted.
            [
                'first_name' => 'Neha', 'last_name' => 'Kulkarni',
                'email' => 'neha.kulkarni@zylu.com', 'phone' => '+91 97654 77889',
                'department' => 'Design', 'designation' => 'Lead Product Designer',
                'joined_on' => $today->subYears(5), 'status' => 'active',
            ],
            [
                'first_name' => 'Rohan', 'last_name' => 'Iyer',
                'email' => 'rohan.iyer@zylu.com', 'phone' => '+91 98989 99001',
                'department' => 'Engineering', 'designation' => 'Senior Backend Engineer',
                'joined_on' => $today->subYears(4)->subMonths(11), 'status' => 'active',
            ],
            // Inactive for years — never highlighted, regardless of tenure.
            [
                'first_name' => 'Sneha', 'last_name' => 'Patel',
                'email' => 'sneha.patel@zylu.com', 'phone' => '+91 91234 56780',
                'department' => 'Human Resources', 'designation' => 'HR Business Partner',
                'joined_on' => $today->subYears(7), 'status' => 'inactive',
            ],
            [
                'first_name' => 'Karan', 'last_name' => 'Malhotra',
                'email' => 'karan.malhotra@zylu.com', 'phone' => '+91 93456 78901',
                'department' => 'Marketing', 'designation' => 'Growth Marketing Manager',
                'joined_on' => $today->subYears(3), 'status' => 'active',
            ],
            [
                'first_name' => 'Divya', 'last_name' => 'Rao',
                'email' => 'divya.rao@zylu.com', 'phone' => '+91 94567 89012',
                'department' => 'Finance', 'designation' => 'Finance Manager',
                'joined_on' => $today->subYears(9)->subMonths(3), 'status' => 'inactive',
            ],
            [
                'first_name' => 'Aditya', 'last_name' => 'Verma',
                'email' => 'aditya.verma@zylu.com', 'phone' => '+91 95678 90123',
                'department' => 'Operations', 'designation' => 'Operations Lead',
                'joined_on' => $today->subYears(6)->subMonths(7), 'status' => 'active',
            ],
            [
                'first_name' => 'Ishita', 'last_name' => 'Bose',
                'email' => 'ishita.bose@zylu.com', 'phone' => '+91 96789 01234',
                'department' => 'Customer Success', 'designation' => 'Customer Success Manager',
                'joined_on' => $today->subYears(5)->subMonths(2), 'status' => 'active',
            ],
            [
                'first_name' => 'Manav', 'last_name' => 'Joshi',
                'email' => 'manav.joshi@zylu.com', 'phone' => '+91 97890 12345',
                'department' => 'Engineering', 'designation' => 'Frontend Engineer',
                'joined_on' => $today->subYears(2), 'status' => 'active',
            ],
            [
                'first_name' => 'Tanvi', 'last_name' => 'Shah',
                'email' => 'tanvi.shah@zylu.com', 'phone' => '+91 98901 23456',
                'department' => 'Design', 'designation' => 'Product Designer',
                'joined_on' => $today->subYear(), 'status' => 'active',
            ],
            [
                'first_name' => 'Sameer', 'last_name' => 'Khan',
                'email' => 'sameer.khan@zylu.com', 'phone' => '+91 99012 34567',
                'department' => 'Sales', 'designation' => 'Sales Development Representative',
                'joined_on' => $today->subMonths(3), 'status' => 'active',
            ],
        ];

        foreach ($employees as $data) {
            Employee::updateOrCreate(
                ['email' => $data['email']],
                [...$data, 'joined_on' => $data['joined_on']->toDateString()],
            );
        }
    }
}
