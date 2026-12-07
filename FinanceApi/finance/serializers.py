from rest_framework import serializers
from rest_framework.validators import UniqueTogetherValidator
from .models import IncomeSource, ExpenseCategory, MonthRecord, MonthlyIncome, Expense, FinancialGoal, Budget, Task
from datetime import date

class BudgetSerializer(serializers.ModelSerializer):
    class Meta:
        model = Budget
        fields = '__all__'
        read_only_fields = ('user',)

class IncomeSourceSerializer(serializers.ModelSerializer):
    user = serializers.HiddenField(default=serializers.CurrentUserDefault())
    
    class Meta:
        model = IncomeSource
        fields = '__all__'
        validators = [
            UniqueTogetherValidator(
                queryset=IncomeSource.objects.all(),
                fields=['user', 'name'],
                message="You cant create the same category twice."
            )
        ]

class ExpenseCategorySerializer(serializers.ModelSerializer):
    user = serializers.HiddenField(default=serializers.CurrentUserDefault())
    
    class Meta:
        model = ExpenseCategory
        fields = '__all__'
        validators = [
            UniqueTogetherValidator(
                queryset=ExpenseCategory.objects.all(),
                fields=['user', 'name'],
                message="You cant create the same category twice."
            )
        ]

class MonthlyIncomeSerializer(serializers.ModelSerializer):
    class Meta:
        model = MonthlyIncome
        fields = '__all__'
        read_only_fields = ('amount',) # Amount is calculated for hourly, or provided for others.
        # Actually, let's keep amount writable for manual overrides, but we should make sure the logic is clear.
        read_only_fields = ()

    def validate(self, data):
        source = data.get('source')
        # If updating, source might not be in data, so we need to fetch it from instance if not present
        if not source and self.instance:
            source = self.instance.source
            
        if source and source.type == 'hourly':
            if not data.get('hourly_rate') or not data.get('hours_worked'):
                 # It's acceptable to provide just 'amount' if the user just wants to override it,
                 # but if they want the calculation, they need both.
                 # Let's check: if amount is NOT provided, then rate/hours are REQUIRED.
                 if not data.get('amount'):
                    raise serializers.ValidationError("For hourly work, you must provide either (hourly_rate AND hours_worked) OR a total amount.")
        return data
class ExpenseSerializer(serializers.ModelSerializer):
    class Meta:
        model = Expense
        fields = '__all__'

class MonthRecordSerializer(serializers.ModelSerializer):
    incomes = MonthlyIncomeSerializer(many=True, read_only=True)
    expenses = ExpenseSerializer(many=True, read_only=True)
    user = serializers.HiddenField(default=serializers.CurrentUserDefault())
    
    class Meta:
        model = MonthRecord
        fields = ('id', 'year', 'month', 'incomes', 'expenses', 'user')
        validators = [
            UniqueTogetherValidator(
                queryset=MonthRecord.objects.all(),
                fields=['user', 'year', 'month'],
                message="You cant create a same month record more than once"
            )
        ]

    def validate(self, data):
        # future date validation matching models.py.clean()
        today = date.today()
        limit_year = today.year + 1
        limit_month = today.month
        
        record_year = data.get('year')
        record_month = data.get('month')
        
        if record_year > limit_year or (record_year == limit_year and record_month > limit_month):
             raise serializers.ValidationError(f"You cannot create a record more than 1 year in the future. (Max: {limit_month}/{limit_year})")
        
        return data

class FinancialGoalSerializer(serializers.ModelSerializer):
    class Meta:
        model = FinancialGoal
        fields = '__all__'
        read_only_fields = ('user',)


class TaskSerializer(serializers.ModelSerializer):
    class Meta:
        model = Task
        fields = '__all__'
        read_only_fields = ('user', 'created_at')
