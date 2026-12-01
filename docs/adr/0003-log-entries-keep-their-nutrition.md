# Log entries keep their own nutrition

Each Log entry stores the nutrition it had when it was logged, alongside a reference to its Food. Food data changes underneath the log: USDA refreshes twice a year, Open Food Facts products get edited, and users edit Custom foods and Recipes. Copying the numbers means past Days, Expenditure estimates and the values written to Apple Health never change silently. The Food reference is kept for "log again" and recents; if it no longer resolves, the entry still shows correctly.

The same rule applies to the items of a Saved meal and the ingredients of a Recipe: each keeps the nutrition of its Portion from when it was added. A Saved meal or Recipe therefore keeps working when an ingredient Custom food is deleted or the branded foods index isn't downloaded, at the cost that editing a Custom food doesn't flow into Saved meals or Recipes that already use it.
