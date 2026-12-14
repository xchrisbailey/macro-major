# Macro Major

A pay-once iPhone macro tracker: log what you eat, see what's left of the day's **Targets**, and let those targets adapt each week from **Trend weight** and intake.

## Language

### Foods

**Food**:
Anything with known nutrition that can be logged. Every food has exactly one **Food source**.
_Avoid_: Item, product (except in **Open Food Facts product**)

**Food source**:
Where a **Food**'s nutrition comes from: generic, branded, Open Food Facts, custom or recipe.
_Avoid_: Database, provider

**Generic food**:
A **Food** from USDA's generic datasets, such as "Banana, raw", bundled with the app.
_Avoid_: Common food, whole food

**Branded food**:
A packaged **Food** from USDA's branded data, with a brand and usually a barcode.

**Open Food Facts product**:
A **Food** fetched from Open Food Facts by barcode or name, kept on the phone after first use.

**Custom food**:
A **Food** the user typed in by hand, including one made when a scanned barcode isn't found.
_Avoid_: User food, manual food

**Recipe**:
A **Food** built from ingredient **Foods** and a yield (number of servings or cooked weight).

**Macros**:
Calories, protein, carbs and fat.
_Avoid_: Nutrients (too broad)

**Measure**:
A named household unit a **Food** can be logged in, with its weight in grams, such as "1 cup", "1 slice" or the package's serving.
_Avoid_: Unit, serving size

**Portion**:
How much of a **Food** was eaten: a number of a **Measure**, or a weight in grams or ounces.
_Avoid_: Amount, serving

### Logging

**Day**:
One calendar date in the user's local time; the unit the log and **Targets** are counted in.

**Meal**:
One of the four fixed slots in a **Day**: breakfast, lunch, dinner or snacks.
_Avoid_: Meal for a reusable group of foods (that's a **Saved meal**)

**Log entry**:
One **Food** at one **Portion** in one **Meal**, keeping the nutrition it had when it was logged.
_Avoid_: Diary entry, log item

**Quick add**:
A **Log entry** with calories and **Macros** (and optional extra nutrients) without a **Food**, typed in directly or pre-filled from a **Log link**.

**Log link**:
A link opened from another app or shortcut to pre-fill a **Quick add** confirmation for a **Day** and **Meal**.
_Avoid_: Share payload, import URL

**Saved meal**:
A named group of **Foods** and **Portions** that becomes several **Log entries** in one tap.
_Avoid_: Combo, meal template

**Text log**:
Logging by describing food in a sentence, which the app turns into proposed **Log entries** for the user to confirm.
_Avoid_: AI log, natural-language entry

**Logged day**:
A **Day** that counts toward **Expenditure**: one with at least one **Log entry** that the user hasn't marked incomplete, or one with no entries that the user marked complete (a fasting day).
_Avoid_: Complete day, tracked day

### Body and targets

**Weigh-in**:
One body-weight reading on a **Day**, entered in the app or read from Apple Health.

**Trend weight**:
The smoothed weight derived from **Weigh-ins**; the number the app reasons with instead of any single weigh-in.
_Avoid_: Average weight, moving average

**Goal**:
Lose, maintain or gain weight, with a weekly rate.

**Expenditure**:
The estimated calories the user burns per day: first from the setup calculator, then re-estimated from intake on **Logged days** and the change in **Trend weight**.
_Avoid_: TDEE, maintenance, burn

**Macro split**:
The rules that turn a calorie target into grams: protein per unit of body weight, a fat floor, and carbs as the remainder.

**Targets**:
The calories, protein, carbs and fat the user aims for each **Day**, set from **Expenditure**, **Goal** and **Macro split**.
_Avoid_: Goals (that's **Goal**), budget, plan

**Check-in**:
The weekly moment, on the user's chosen weekday, when the app shows the new **Expenditure** and proposed **Targets** for the user to accept or decline.
_Avoid_: Update, recalculation, review
