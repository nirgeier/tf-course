# Guided Lab: String, Collection & Numeric Functions

## Before you start
  - Work through the lesson material - everything runs in terraform console, nothing is applied.

## Scope
  - String functions (format, split/join, regex vs regexall)
  - Collection functions (keys/values, merge, lookup, setproduct, zipmap)
  - Numeric and conversion functions
  - Filesystem guards and CIDR math

## Exercises
1. In terraform console, evaluate one expression from each of the four function families.
2. Explain the difference between regex and regexall using "v1.2.3".
3. Build a subnet list for three AZs from 10.0.0.0/16 with cidrsubnet and a for expression.
4. Use zipmap to turn a list of names and a list of ports into a map, then preview the keys a for_each would produce.
5. Read a JSON file with file + jsondecode (create a small one if needed) and pull one value out.
6. Show why lookup(map, key, default) is safer than map[key] for a missing key.

## Goal
Finish able to reach for the right function without guessing - and to verify every expression in the console first.
