# Branded search from an on-device USDA index

Type-ahead search for packaged foods runs against a trimmed USDA Branded Foods index on the phone, delivered as an Apple-hosted asset pack and refreshed twice a year, not against a live API. Open Food Facts stays live for barcodes the index doesn't have and as an on-press "Search more" fallback. This keeps the app free of servers, API keys and per-request limits, and USDA's data is public domain, so storing it raises no licence questions.

## Considered Options

- **Open Food Facts on-press search only**: capped at 10 searches a minute and documented as unfit for search-as-you-type; too slow next to MyFitnessPal.
- **Open Food Facts dump as the index**: ODbL share-alike would make the shipped database an adapted database we'd have to offer under ODbL.
- **FatSecret Premier Free**: real autocomplete and restaurant foods, but needs a proxy server with fixed IPs and approval. The runner-up if a small server ever becomes acceptable, possibly only for restaurant foods.
- **Edamam, Nutritionix, Chomp, Spoonacular**: monthly fees and short caching limits that break a one-time price.

## Consequences

- Restaurant chain foods will be thin; that's the known gap against MyFitnessPal.
- USDA branded data has no popularity signal, so the app ranks results itself.
