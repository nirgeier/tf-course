# Guided Lab: Conditionals, try/can & Type Conversions

## Before you start
  - Work through the lesson material - a terraform console session and one variable to play with.

## Scope
  - Conditional expressions and their type rules
  - try() and can() as safe-evaluation tools
  - Type constraints, conversions and for_each preparation
  - Fallback chains with coalesce/try

## Exercises
1. Evaluate every expression in sections 01-04 of the lesson in terraform console.
2. Write a locals block with a try fallback chain for an instance type (override, else env-based default) and test it with and without the override.
3. Compute subnets with cidrsubnet + range when none are provided, and validate the provided case with length().
4. Feed a plain list into for_each, read the error, then fix it with toset() and re-test.
5. Break one expression on purpose (missing file or wrong type), read the error message, and repair it with try/can.
6. Show that "5" > "10" is true lexicographically and fix the comparison with tonumber.

## Goal
Finish able to write resilient expressions - decisions, fallbacks and conversions - and to debug them from the error message up.
