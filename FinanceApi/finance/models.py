from django.db import models
from django.conf import settings
from django.utils.translation import gettext_lazy as _
from django.core.validators import MinValueValidator, MaxValueValidator
from django.core.exceptions import ValidationError
from datetime import date

class IncomeSource(models.Model):
    INCOME_TYPES = (
        ('salary', 'Salary (Fixed)'),
        ('hourly', 'Hourly'),
        ('variable', 'Variable/Side Hustle'),
    )
    user = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name='income_sources')
    name = models.CharField(max_length=100)
    type = models.CharField(max_length=20, choices=INCOME_TYPES, default='variable')

    def __str__(self):
        return f"{self.name} ({self.get_type_display()})"

class ExpenseCategory(models.Model):
    user = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name='expense_categories')
    name = models.CharField(max_length=100)

    class Meta:
        verbose_name_plural = "Expense Categories"

    def __str__(self):
        return self.name

class MonthRecord(models.Model):
    user = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name='month_records')
    year = models.PositiveIntegerField(validators=[MinValueValidator(2000)])
    month = models.PositiveIntegerField(validators=[MinValueValidator(1), MaxValueValidator(12)])

    class Meta:
        unique_together = ('user', 'year', 'month')
        ordering = ['-year', '-month']

    def clean(self):
        # Allow creating records only up to 1 year in the future
        import datetime
        today = datetime.date.today()
        
        # Calculate the deadline (1 year from now)
        # Identify the month 1 year from now (same month, next year)
        limit_year = today.year + 1
        limit_month = today.month
        
        # Current record date
        record_year = self.year
        record_month = self.month
        
        # Check if record is beyond the limit
        if record_year > limit_year or (record_year == limit_year and record_month > limit_month):
             raise ValidationError(f"You cannot create a record more than 1 year in the future. (Max: {limit_month}/{limit_year})")

    def save(self, *args, **kwargs):
        super().save(*args, **kwargs)

    def __str__(self):
        return f"{self.user} - {self.month}/{self.year}"

class MonthlyIncome(models.Model):
    month_record = models.ForeignKey(MonthRecord, on_delete=models.CASCADE, related_name='incomes')
    source = models.ForeignKey(IncomeSource, on_delete=models.CASCADE)
    amount = models.PositiveIntegerField(help_text="Total earnings for this month")
    
    # New fields for hourly calculation
    hourly_rate = models.DecimalField(max_digits=10, decimal_places=2, null=True, blank=True)
    hours_worked = models.DecimalField(max_digits=6, decimal_places=2, null=True, blank=True)
    
    notes = models.TextField(blank=True)

    def save(self, *args, **kwargs):
        # Auto-calculate amount if hourly details are provided and amount is not manually set (or needs override)
        if self.source.type == 'hourly' and self.hourly_rate and self.hours_worked:
            self.amount = self.hourly_rate * self.hours_worked
        super().save(*args, **kwargs)

    def __str__(self):
        return f"{self.source.name}: {self.amount}"

class Expense(models.Model):
    month_record = models.ForeignKey(MonthRecord, on_delete=models.CASCADE, related_name='expenses')
    category = models.ForeignKey(ExpenseCategory, on_delete=models.CASCADE)
    amount = models.PositiveIntegerField()
    description = models.CharField(max_length=255, blank=True)
    date = models.DateField()

    def __str__(self):
        return f"{self.category.name}: {self.amount}"

class FinancialGoal(models.Model):
    user = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name='financial_goals')
    name = models.CharField(max_length=100)
    target_amount = models.PositiveIntegerField()
    current_amount = models.PositiveIntegerField(default=0)
    deadline = models.DateField(null=True, blank=True)
    is_completed = models.BooleanField(default=False)
    created_at = models.DateTimeField(auto_now_add=True)
    completed_at = models.DateTimeField(null=True, blank=True)

    def __str__(self):
        return self.name

class Budget(models.Model):
    user = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name='budgets')
    category = models.ForeignKey(ExpenseCategory, on_delete=models.CASCADE)
    month_record = models.ForeignKey(MonthRecord, on_delete=models.CASCADE, related_name='budgets')
    amount = models.PositiveIntegerField(help_text="Budget limit for this category in this month")

    class Meta:
        unique_together = ('user', 'category', 'month_record')

    def __str__(self):
        return f"{self.category.name} Budget: {self.amount}"


class Task(models.Model):
    PRIORITY_CHOICES = (
        ('low', 'Low'),
        ('medium', 'Medium'),
        ('high', 'High'),
    )

    user = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name='tasks')
    title = models.CharField(max_length=200)
    notes = models.TextField(blank=True, default='')
    due_date = models.DateField(null=True, blank=True)
    priority = models.CharField(max_length=10, choices=PRIORITY_CHOICES, default='medium')
    is_completed = models.BooleanField(default=False)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['-created_at']

    def __str__(self):
        return self.title
