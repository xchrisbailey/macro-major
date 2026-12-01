# Text log: the model never supplies nutrition

Text log uses Apple's on-device Foundation Models only to split a sentence into items (food name, quantity, unit, preparation). Each item is then matched against the app's own Foods, and every number shown comes from those Foods. A small on-device model will invent plausible calorie counts; matching keeps the numbers traceable to a Food the user can inspect and change. The feature is hidden when the device isn't eligible or the model isn't ready.
