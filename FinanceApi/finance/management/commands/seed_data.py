from django.core.management.base import BaseCommand
from django.contrib.auth import get_user_model
from finance.models import IncomeSource, ExpenseCategory, MonthRecord, MonthlyIncome, Expense, FinancialGoal, Budget
from datetime import date
import random

def create_mock_data():
    User = get_user_model()
    # 1. Create Test User
    user, created = User.objects.get_or_create(email='test@example.com')
    if created:
        user.set_password('password123')
        user.first_name = 'Test'
        user.last_name = 'User'
        user.save()
        print(f'Created user: {user.email} (password: password123)')
    else:
        print(f'Using existing user: {user.email}')

    # 2. Income Sources
    sources_data = [
        {'name': 'Main Job', 'type': 'salary'},
        {'name': 'Freelance Gigs', 'type': 'variable'}, 
        {'name': 'Weekend Barista', 'type': 'hourly'}
    ]
    
    income_sources = []
    for s_data in sources_data:
        source, _ = IncomeSource.objects.get_or_create(user=user, name=s_data['name'], defaults={'type': s_data['type']})
        income_sources.append(source)

    # 3. Expense Categories
    categories_names = ['Rent', 'Food & Groceries', 'Transport', 'Utilities', 'Entertainment', 'Healthcare']
    categories = []
    for c_name in categories_names:
        cat, _ = ExpenseCategory.objects.get_or_create(user=user, name=c_name)
        categories.append(cat)

    # 4. Month Records (Jan - Mar 2026)
    months = [(2026, 1), (2026, 2), (2026, 3)]
    
    for year, month in months:
        record, created = MonthRecord.objects.get_or_create(user=user, year=year, month=month)
        
        # Add a Budget for Food
        food_cat = next((c for c in categories if c.name == 'Food & Groceries'), None)
        if food_cat:
             Budget.objects.get_or_create(
                user=user,
                category=food_cat,
                month_record=record,
                defaults={'amount': 600.00}
            )

        # Incomes
        # A. Salary (Fixed)
        if income_sources:
             MonthlyIncome.objects.get_or_create(
                month_record=record,
                source=income_sources[0], # Main Job
                defaults={'amount': 3500.00, 'notes': 'Regular monthly salary'}
            )
            
        # Expenses - Rent
        rent_cat = next((c for c in categories if c.name == 'Rent'), None)
        if rent_cat:
            Expense.objects.get_or_create(
                month_record=record,
                category=rent_cat,
                defaults={'amount': 1200.00, 'description': 'Monthly Rent', 'date': date(year, month, 1)}
            )

        # Random Expenses
        for _ in range(5):
            cat = random.choice(categories)
            day = random.randint(1, 28)
            amount = round(random.uniform(10, 100), 2)
            Expense.objects.create(
                month_record=record,
                category=cat,
                amount=amount,
                description=f'Random purchase for {cat.name}',
                date=date(year, month, day)
            )

    # 5. Financial Goal
    FinancialGoal.objects.get_or_create(
        user=user, 
        name='New MacBook', 
        defaults={
            'target_amount': 2500.00,
            'current_amount': 500.00,
            'deadline': date(2026, 12, 31)
        }
    )

class Command(BaseCommand):
    help = 'Seeds the database with mock data for testing'

    def handle(self, *args, **kwargs):
        self.stdout.write('Seeding data...')
        create_mock_data()
        self.stdout.write(self.style.SUCCESS('Successfully seeded database!'))
