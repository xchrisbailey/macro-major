# Log entries keep their own nutrition

Each Log entry stores the nutrition it had when it was logged, alongside a reference to its Food. Food data changes underneath the log: USDA refreshes twice a year, Open Food Facts products get edited, and users edit Custom foods and Recipes. Copying the numbers means past Days, Expenditure estimates and the values written to Apple Health never change silently. The Food reference is kept for "log again" and recents; if it no longer resolves, the entry still shows correctly.
