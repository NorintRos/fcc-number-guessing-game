#!/usr/bin/env bash

PSQL="psql --username=freecodecamp --dbname=periodic_table -t --no-align -c"

# No argument -> prompt message
if [[ -z "$1" ]]; then
  echo "Please provide an element as an argument."
  exit 0
fi

INPUT="$1"

# Decide how to search: number vs symbol/name
if [[ "$INPUT" =~ ^[0-9]+$ ]]; then
  # atomic number
  QUERY_CONDITION="e.atomic_number = $INPUT"
else
  # try symbol (case-insensitive) then name (case-insensitive)
  # We'll combine with OR to permit one query
  # prefer exact symbol match before name when both match
  QUERY_CONDITION="(LOWER(e.symbol) = LOWER('$INPUT') OR LOWER(e.name) = LOWER('$INPUT'))"
fi

RESULT="$($PSQL "
  SELECT
    e.atomic_number,
    e.name,
    e.symbol,
    t.type,
    p.atomic_mass,
    p.melting_point_celsius,
    p.boiling_point_celsius
  FROM elements e
  JOIN properties p USING(atomic_number)
  JOIN types t ON p.type_id = t.type_id
  WHERE $QUERY_CONDITION
  ORDER BY
    -- prefer symbol exact match first if both match
    (CASE WHEN LOWER(e.symbol) = LOWER('$INPUT') THEN 0 ELSE 1 END),
    e.atomic_number
  LIMIT 1;
")"

if [[ -z "$RESULT" ]]; then
  echo "I could not find that element in the database."
  exit 0
fi

IFS='|' read -r ATOMIC_NUMBER NAME SYMBOL TYPE MASS MP BP <<< "$RESULT"

# Output format exactly as required
echo "The element with atomic number $ATOMIC_NUMBER is $NAME ($SYMBOL). It's a $TYPE, with a mass of ${MASS} amu. $NAME has a melting point of ${MP} celsius and a boiling point of ${BP} celsius."
