import unittest
from datetime import date, timedelta
from decimal import Decimal as D

from app.engines import billing, deload, muscle
from app.engines.muscle import Status, WorkItem


class MuscleTests(unittest.TestCase):
    def test_factors(self):
        r = muscle.analyze([WorkItem(4, ("chest",), ("triceps", "front_delts"))])
        self.assertEqual(r["chest"].direct, 4.0)
        self.assertEqual(r["triceps"].indirect, 2.0)
        self.assertEqual(r["triceps"].effective, 2.0)

    def test_status_bands(self):
        def st(sets):
            return muscle.analyze([WorkItem(sets, ("chest",))])["chest"].status
        self.assertEqual(st(7), Status.LOW)
        self.assertEqual(st(9), Status.BELOW_OPTIMAL)
        self.assertEqual(st(10), Status.OPTIMAL)
        self.assertEqual(st(16), Status.OPTIMAL)
        self.assertEqual(st(18), Status.ABOVE_OPTIMAL)
        self.assertEqual(st(19), Status.OVERLOAD)

    def test_overlap_warning(self):
        # triceps: 4 direct + (12 sets bench * 0.5 = 6) -> 6/10 = 0.6 > 0.55
        r = muscle.analyze([WorkItem(12, ("chest",), ("triceps",)), WorkItem(4, ("triceps",))])
        self.assertTrue(r["triceps"].overlap_warning)
        self.assertFalse(r["chest"].overlap_warning)

    def test_same_muscle_not_double_counted(self):
        r = muscle.analyze([WorkItem(3, ("chest",), ("chest",))])
        self.assertEqual(r["chest"].effective, 3.0)


class BillingTests(unittest.TestCase):
    def test_fee(self):
        self.assertEqual(billing.monthly_fee(0), D("250.00"))
        self.assertEqual(billing.monthly_fee(10), D("250.00"))
        self.assertEqual(billing.monthly_fee(11), D("270.00"))
        self.assertEqual(billing.monthly_fee(25), D("550.00"))

    def test_vat(self):
        self.assertEqual(billing.with_vat(D("250")), (D("37.50"), D("287.50")))

    def test_rates(self):
        self.assertEqual(billing.commission_rate(0), D("0"))
        self.assertEqual(billing.commission_rate(1), D("0.15"))
        self.assertEqual(billing.commission_rate(11), D("0.15"))
        self.assertEqual(billing.commission_rate(12), D("0.20"))
        self.assertEqual(billing.commission_rate(24), D("0.20"))
        self.assertEqual(billing.commission_rate(25), D("0.25"))

    def test_lock_within_window(self):
        start = date(2027, 1, 1)
        refs = [billing.Referred(start, 2, start + timedelta(days=80), True) for _ in range(25)]
        res = billing.founder_commission(start, refs, D("10000"))
        self.assertTrue(res.locked_25)
        self.assertEqual(res.amount_sar, D("2500.00"))
        # later 10 coaches leave -> still 25% because it is permanent
        for i in range(10):
            refs[i] = billing.Referred(start, 2, refs[i].qualified_on, False)
        self.assertEqual(billing.founder_commission(start, refs, D("100")).rate, D("0.25"))

    def test_one_paid_cycle_not_qualified(self):
        start = date(2027, 1, 1)
        refs = [billing.Referred(start, 1, None, True)] * 5
        self.assertEqual(billing.founder_commission(start, refs, D("1000")).rate, D("0"))


class DeloadTests(unittest.TestCase):
    items = [deload.PlanItem("a", 4, 100.0, ("chest",)), deload.PlanItem("b", 3, 40.0, ("quads",))]

    def test_red_readiness(self):
        ch = deload.auto_deload(self.items, 40, set())
        self.assertEqual([(c.after.sets, c.after.weight_kg) for c in ch], [(2, 90.0), (1, 36.0)])

    def test_green_no_change(self):
        self.assertEqual(deload.auto_deload(self.items, 80, set()), [])

    def test_injury_only_affected(self):
        ch = deload.auto_deload(self.items, 80, {"quads"})
        self.assertEqual(len(ch), 1)
        self.assertEqual((ch[0].after.sets, ch[0].after.weight_kg), (1, 32.0))

    def test_bands(self):
        self.assertEqual([deload.readiness_band(s) for s in (75, 74, 50, 49)],
                         ["green", "amber", "amber", "red"])


if __name__ == "__main__":
    unittest.main()
