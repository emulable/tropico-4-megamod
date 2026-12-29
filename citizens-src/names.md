# Name lists for Tropico 4: the Caribbean and Latin America

Tropico is a made-up Caribbean island in the Cold War years. The game names its islanders from one list of
Spanish first names and 62 Spanish family names. We are widening the lists so that more of the real Caribbean
and Latin America is represented. Every name must be a real name in ordinary use in that place, plausible for
someone born between about 1890 and 1990. No joke names, no puns, no names picked for their meaning.

The game's own Spanish lists are in `C:\Games\Tropico 4\Packs\boot\persist\Game\Game\names.lua`, lines 916 to
1617 (`Male`, `Female`, `Family`; each entry looks like `"[[12484][Alonso][]]"`, the name is the middle part).
Read them and do NOT repeat a name that is already there.

Rules:

- Plain ASCII only: no accents, no tilde, no cedilla (Jose, Nunez, Joao, Conceicao, Helene). No double quote
  or backslash. A hyphen, an apostrophe or a space inside a name is fine (Jean-Baptiste, D'Oliveira, De la Cruz).
- First and family names are drawn separately and combined at random, so every first name must sit well with
  every family name of the same list.
- Leave out the family names of the region's well-known twentieth-century rulers and revolutionaries (for
  example Castro, Batista, Trujillo, Duvalier, Somoza, Pinochet, Noriega, Peron, Stroessner, Guevara), so that
  no random pair reads as a real person.
- No duplicates inside a list. Order does not matter.

Write ONE file, `bank/names.lua`, with
exactly these six tables (tab-indented, about eight names to a row), and nothing else:

```lua
SPANISH = {
	Male = { "Name", "Name", ... },
	Female = { ... },
	Family = { ... },
},
```

1. `SPANISH` - the Spanish-speaking Caribbean and Latin America: Cuba, the Dominican Republic, Puerto Rico,
   Venezuela, Colombia, Panama, Central America, Mexico, the Andes, the Southern Cone. Include names of
   indigenous origin that are in everyday use there (first names such as Xochitl, Itzel, Nayeli, Anacaona,
   Cuauhtemoc; family names such as Quispe, Mamani, Canul, Pech, Huaman), Afro-Caribbean and Canarian family
   names common in Cuba and the Dominican Republic, and Basque-origin family names common across the region.
   At least 160 male first names, 160 female first names, 220 family names.
2. `ANGLO` - the English-speaking Caribbean: Jamaica, the Bahamas, Trinidad and Tobago, Barbados, Guyana,
   Belize, the smaller islands. At least 70 / 70 / 100.
3. `HAITI` - Haiti and the French Caribbean (Martinique, Guadeloupe). At least 60 / 60 / 90.
4. `INDO` - Indo-Caribbean families of Trinidad, Guyana and Suriname (Hindu and Muslim names as used there).
   At least 40 / 40 / 60.
5. `BRAZIL` - Brazil. At least 50 / 50 / 70.
6. `DUTCH` - Aruba, Curacao, Bonaire, Suriname (Dutch, Papiamento and Surinamese names). At least 30 / 30 / 45.

Write ONLY that file. Do not edit anything else. When done, reply with the counts per list and anything you
were unsure about (names you left out as doubtful, for example).
