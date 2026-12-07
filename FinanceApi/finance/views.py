from rest_framework import viewsets, permissions
from rest_framework.views import APIView
from rest_framework.response import Response
from .models import IncomeSource, ExpenseCategory, MonthRecord, MonthlyIncome, Expense, FinancialGoal, Budget, Task
from .serializers import (
    IncomeSourceSerializer, ExpenseCategorySerializer, MonthRecordSerializer,
    MonthlyIncomeSerializer, ExpenseSerializer, FinancialGoalSerializer, BudgetSerializer, TaskSerializer
)
from django.db.models import Sum, Q
from django.db import models
from django.utils import timezone

class OwnerViewSet(viewsets.ModelViewSet):
    """Base ViewSet that ensures objects belong to the authenticated user."""
    permission_classes = (permissions.IsAuthenticated,)

    def get_queryset(self):
        return self.queryset.filter(user=self.request.user)

    def perform_create(self, serializer):
        serializer.save(user=self.request.user)

class IncomeSourceViewSet(OwnerViewSet):
    queryset = IncomeSource.objects.all()
    serializer_class = IncomeSourceSerializer

class ExpenseCategoryViewSet(OwnerViewSet):
    queryset = ExpenseCategory.objects.all()
    serializer_class = ExpenseCategorySerializer

class MonthRecordViewSet(OwnerViewSet):
    queryset = MonthRecord.objects.all()
    serializer_class = MonthRecordSerializer

from rest_framework.decorators import action
from rest_framework import status

class FinancialGoalViewSet(OwnerViewSet):
    queryset = FinancialGoal.objects.all()
    serializer_class = FinancialGoalSerializer

    def destroy(self, request, *args, **kwargs):
        instance = self.get_object()
        if instance.is_completed:
            return Response({"error": "Completed goals cannot be deleted."}, status=status.HTTP_400_BAD_REQUEST)
        return super().destroy(request, *args, **kwargs)

    @action(detail=True, methods=['post'])
    def commit_money(self, request, pk=None):
        goal = self.get_object()
        amount = request.data.get('amount')
        
        if not amount:
            return Response({"error": "Amount is required."}, status=status.HTTP_400_BAD_REQUEST)
        
        try:
            amount = int(amount)
        except ValueError:
            return Response({"error": "Invalid amount."}, status=status.HTTP_400_BAD_REQUEST)
            
        if amount <= 0:
            return Response({"error": "Amount must be positive."}, status=status.HTTP_400_BAD_REQUEST)

        # Check balance
        # We need to calculate balance again or call the BalanceView logic
        # For simplicity, let's reuse the logic
        today = date.today()
        from django.db.models import Q
        records = MonthRecord.objects.filter(
            Q(year__lt=today.year) | Q(year=today.year, month__lte=today.month),
            user=request.user
        )
        total_income = 0
        total_expense = 0
        for record in records:
            total_income += record.incomes.aggregate(total=Sum('amount'))['total'] or 0
            total_expense += record.expenses.aggregate(total=Sum('amount'))['total'] or 0
        
        current_balance = total_income - total_expense
        total_savings_pending = FinancialGoal.objects.filter(
            user=request.user, 
            is_completed=False
        ).aggregate(total=Sum('current_amount'))['total'] or 0
        usable_balance = current_balance - total_savings_pending

        if usable_balance < amount:
            return Response({"error": "Insufficient balance to commit to goal."}, status=status.HTTP_400_BAD_REQUEST)
        
        if goal.current_amount + amount > goal.target_amount:
            return Response({"error": "Cannot commit more than target amount."}, status=status.HTTP_400_BAD_REQUEST)

        goal.current_amount += amount
        goal.save()
        return Response(FinancialGoalSerializer(goal).data)

    @action(detail=True, methods=['post'])
    def deduct_money(self, request, pk=None):
        goal = self.get_object()
        amount = request.data.get('amount')
        
        if not amount:
            return Response({"error": "Amount is required."}, status=status.HTTP_400_BAD_REQUEST)
            
        try:
            amount = int(amount)
        except ValueError:
            return Response({"error": "Invalid amount."}, status=status.HTTP_400_BAD_REQUEST)
            
        if amount <= 0:
            return Response({"error": "Amount must be positive."}, status=status.HTTP_400_BAD_REQUEST)
            
        if amount > goal.current_amount:
            return Response({"error": "Cannot deduct more than currently saved."}, status=status.HTTP_400_BAD_REQUEST)

        goal.current_amount -= amount
        goal.save()
        return Response(FinancialGoalSerializer(goal).data)

    @action(detail=True, methods=['post'])
    def complete_goal(self, request, pk=None):
        goal = self.get_object()
        if goal.current_amount < goal.target_amount:
            return Response({"error": "Goal target not yet reached."}, status=status.HTTP_400_BAD_REQUEST)
            
        from django.utils import timezone
        now = timezone.now()
        
        goal.is_completed = True
        goal.completed_at = now
        goal.save()
        
        # Create Expense for the completed goal
        # 1. Ensure "Goal" category exists for user
        category, _ = ExpenseCategory.objects.get_or_create(user=request.user, name="Goal")
        
        # 2. Get or create MonthRecord for current month
        month_record, _ = MonthRecord.objects.get_or_create(
            user=request.user,
            year=now.year,
            month=now.month
        )
        
        # 3. Create Expense
        Expense.objects.create(
            month_record=month_record,
            category=category,
            amount=goal.current_amount,
            description=goal.name,
            date=now.date()
        )
        
        return Response(FinancialGoalSerializer(goal).data)

# Transactional models don't directly have a 'user' field, they go through 'month_record'
# We need custom logic to ensure they link to a MonthRecord owned by these user.

class MonthlyIncomeViewSet(viewsets.ModelViewSet):
    permission_classes = (permissions.IsAuthenticated,)
    serializer_class = MonthlyIncomeSerializer

    def get_queryset(self):
        return MonthlyIncome.objects.filter(month_record__user=self.request.user)

    def perform_create(self, serializer):
        # Validation that the MonthRecord belongs to user is handled by database/serializer typically,
        # but explicit check is good.
        month_record = serializer.validated_data['month_record']
        if month_record.user != self.request.user:
           raise permissions.exceptions.PermissionDenied("Cannot add income to another user's record.")
        serializer.save()

class ExpenseViewSet(viewsets.ModelViewSet):
    permission_classes = (permissions.IsAuthenticated,)
    serializer_class = ExpenseSerializer

    def get_queryset(self):
        return Expense.objects.filter(month_record__user=self.request.user)

    def perform_create(self, serializer):
        month_record = serializer.validated_data['month_record']
        if month_record.user != self.request.user:
           raise permissions.exceptions.PermissionDenied("Cannot add expenses to another user's record.")
    def perform_create(self, serializer):
        month_record = serializer.validated_data['month_record']
        if month_record.user != self.request.user:
           raise permissions.exceptions.PermissionDenied("Cannot add expenses to another user's record.")
        serializer.save()

class BudgetViewSet(viewsets.ModelViewSet):
    permission_classes = (permissions.IsAuthenticated,)
    serializer_class = BudgetSerializer

    def get_queryset(self):
        return Budget.objects.filter(user=self.request.user)

    def perform_create(self, serializer):
        # Validate month_record ownership
        month_record = serializer.validated_data['month_record']
        if month_record.user != self.request.user:
            raise permissions.exceptions.PermissionDenied("Cannot set budget for another user's record.")
        serializer.save(user=self.request.user)

class ImportPreviousMonthView(APIView):
    permission_classes = (permissions.IsAuthenticated,)

    def post(self, request, pk):
        try:
            target_month = MonthRecord.objects.get(pk=pk, user=request.user)
        except MonthRecord.DoesNotExist:
            return Response({"error": "Target month record not found"}, status=404)

        # Logic to find previous month
        year = target_month.year
        month = target_month.month
        
        prev_year = year
        prev_month = month - 1
        if prev_month == 0:
            prev_month = 12
            prev_year = year - 1
            
        try:
            source_month = MonthRecord.objects.get(user=request.user, year=prev_year, month=prev_month)
        except MonthRecord.DoesNotExist:
            return Response({"error": f"No record found for the previous month ({prev_month}/{prev_year})"}, status=404)

        # Copy Incomes
        incomes_created = 0
        for income in source_month.incomes.all():
            MonthlyIncome.objects.create(
                month_record=target_month,
                source=income.source,
                amount=income.amount,
                hourly_rate=income.hourly_rate,
                hours_worked=income.hours_worked,
                notes=income.notes
            )
            incomes_created += 1

        # Copy Expenses
        expenses_created = 0
        for expense in source_month.expenses.all():
            # We need to set a new date for the expense. 
            # Strategy: Keep the same day of month, but move to new month/year.
            # Handle edge cases (e.g., Jan 31 -> Feb 28)
            
            old_day = expense.date.day
            import calendar
            # Get last day of target month
            _, last_day_target = calendar.monthrange(target_month.year, target_month.month)
            new_day = min(old_day, last_day_target)
            
            from datetime import date
            new_date = date(target_month.year, target_month.month, new_day)

            Expense.objects.create(
                month_record=target_month,
                category=expense.category,
                amount=expense.amount,
                description=expense.description,
                date=new_date
            )
            expenses_created += 1

        return Response({
            "detail": "Import successful",
            "incomes_copied": incomes_created,
            "expenses_copied": expenses_created
        })

from datetime import date
class BalanceView(APIView):
    permission_classes = (permissions.IsAuthenticated,)

    def get(self, request):
        today = date.today()
        current_year = today.year
        current_month = today.month

        # Filter records: year must be <= current_year
        # AND if year == current_year, month must be <= current_month
        # Easier logic: (year < current) OR (year == current AND month <= current)
        
        # We can construct a Q object for clean filtering or just chain logic
        from django.db.models import Q
        records = MonthRecord.objects.filter(
            Q(year__lt=current_year) | Q(year=current_year, month__lte=current_month),
            user=request.user
        )

        total_income = 0
        total_expense = 0

        for record in records:
            # Sum incomes for this valid record
            record_income = record.incomes.aggregate(total=Sum('amount'))['total'] or 0
            total_income += record_income
            
            # Sum expenses for this valid record
            record_expense = record.expenses.aggregate(total=Sum('amount'))['total'] or 0
            total_expense += record_expense

        balance = total_income - total_expense
        
        # Subtract only money saved in PENDING goals
        # Completed goals are now Expenses, so they are already in total_expense
        total_savings_pending = FinancialGoal.objects.filter(
            user=request.user, 
            is_completed=False
        ).aggregate(total=Sum('current_amount'))['total'] or 0
        usable_balance = balance - total_savings_pending

        return Response({
            "currency": request.user.currency,
            "total_income": total_income,
            "total_expense": total_expense,
            "total_savings_pending": total_savings_pending,
            "balance": usable_balance,
            "as_of": f"{current_month}/{current_year}"
        })

from rest_framework.views import APIView
from rest_framework.response import Response

class StatisticsView(APIView):
    permission_classes = (permissions.IsAuthenticated,)

    def get(self, request):
        year = request.query_params.get('year')
        months_count = request.query_params.get('months')
        
        now = timezone.now()
        month_records = MonthRecord.objects.filter(user=request.user)

        if months_count:
            try:
                n = int(months_count)
                # Calculate the start year/month for the last N months
                # e.g. if now is March 2024 and n=6, we want Oct 2023 onwards
                current_total_months = now.year * 12 + (now.month - 1)
                start_total_months = current_total_months - (n - 1)
                
                start_year = start_total_months // 12
                start_month = (start_total_months % 12) + 1
                
                month_records = month_records.filter(
                    models.Q(year__gt=start_year) | 
                    models.Q(year=start_year, month__gte=start_month)
                ).order_by('year', 'month')
            except ValueError:
                pass
        elif year:
            month_records = month_records.filter(year=year).order_by('year', 'month')
        else:
            # Default to current year if nothing provided
            month_records = month_records.filter(year=now.year).order_by('year', 'month')

        # Aggregations
        data = {
            "year": year or str(now.year),
            "period": f"range_{months_count}" if months_count else "year",
            "total_income": 0,
            "total_expense": 0,
            "by_category": {},
            "by_source": {},
            "monthly_breakdown": []
        }

        # We could use database aggregation here, but python loop is easier to read/debug for simple app
        # and lets us structure the JSON exactly how the iOS app likely needs it.
        
        for record in month_records:
            # Month totals
            m_income = sum(i.amount for i in record.incomes.all())
            m_expense = sum(e.amount for e in record.expenses.all())
            
            data["total_income"] += m_income
            data["total_expense"] += m_expense
            
            # Determine if this record is in the future
            is_predicted = (record.year > now.year) or (record.year == now.year and record.month > now.month)
            
            data["monthly_breakdown"].append({
                "month": record.month,
                "year": record.year,
                "income": m_income,
                "expense": m_expense,
                "is_predicted": is_predicted,
                "incomes": [
                    {"source": i.source.name, "amount": i.amount} 
                    for i in record.incomes.all()
                ],
                "expenses": [
                    {"description": e.description or e.category.name, "amount": e.amount} 
                    for e in record.expenses.all()
                ]
            })

            # Category aggregation
            for expense in record.expenses.all():
                cat_name = expense.category.name
                data["by_category"][cat_name] = data["by_category"].get(cat_name, 0) + expense.amount

            # Source aggregation
            for income in record.incomes.all():
                src_name = income.source.name
                data["by_source"][src_name] = data["by_source"].get(src_name, 0) + income.amount

        return Response(data)

class TaskViewSet(OwnerViewSet):
    queryset = Task.objects.all()
    serializer_class = TaskSerializer

    @action(detail=True, methods=['post'])
    def toggle_complete(self, request, pk=None):
        task = self.get_object()
        task.is_completed = not task.is_completed
        task.save()
        return Response(TaskSerializer(task).data)

