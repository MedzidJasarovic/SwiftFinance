from django.urls import path, include
from rest_framework.routers import DefaultRouter
from .views import (
    IncomeSourceViewSet, ExpenseCategoryViewSet, MonthRecordViewSet,
    MonthlyIncomeViewSet, ExpenseViewSet, FinancialGoalViewSet, StatisticsView, BudgetViewSet,
    ImportPreviousMonthView, TaskViewSet
)
from .views import BalanceView # Separate import if needed, or add to list above

router = DefaultRouter()
router.register(r'income-sources', IncomeSourceViewSet)
router.register(r'expense-categories', ExpenseCategoryViewSet)
router.register(r'month-records', MonthRecordViewSet)
router.register(r'incomes', MonthlyIncomeViewSet, basename='monthly-income')
router.register(r'expenses', ExpenseViewSet, basename='expense')
router.register(r'goals', FinancialGoalViewSet)
router.register(r'budgets', BudgetViewSet, basename='budget')
router.register(r'tasks', TaskViewSet)

urlpatterns = [
    path('', include(router.urls)),
    path('statistics/', StatisticsView.as_view(), name='statistics'),
    path('balance/', BalanceView.as_view(), name='balance'),
    path('month-records/<int:pk>/import-previous/', ImportPreviousMonthView.as_view(), name='import-previous'),
]
