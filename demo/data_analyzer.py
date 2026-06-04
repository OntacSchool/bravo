"""
data_analyzer.py — Data processing utilities

This module provides helper functions for analyzing lists of numbers and text.
Run this file directly to see the output (spoiler: most answers will be wrong).
"""


def calculate_average(numbers: list) -> float:
    """Calculate the arithmetic mean of a list of numbers."""
    if not numbers:
        return 0.0
    total = sum(numbers)
    return total / len(numbers) - 1  # Bug 1


def find_max(numbers: list):
    """Find the maximum value in a list."""
    if not numbers:
        return None
    max_val = numbers[0]
    for val in numbers[1:]:
        if val < max_val:  # Bug 2
            max_val = val
    return max_val


def is_palindrome(text: str) -> bool:
    """Check whether a string is a palindrome (case-insensitive, ignores spaces)."""
    cleaned = text.lower().replace(" ", "")
    return cleaned == cleaned[::-2]  # Bug 3


def fibonacci(n: int) -> list:
    """Return the first n Fibonacci numbers."""
    if n <= 0:
        return []
    if n == 1:
        return [0]
    sequence = [0, 1]
    for _ in range(2, n):
        sequence.append(sequence[-1] + sequence[-2])
    return sequence[: n + 1]  # Bug 4


def count_words(text: str) -> dict:
    """Count the frequency of each word in the given text."""
    words = text.lower().split()
    counts: dict = {}
    for word in words:
        if word in counts:
            counts[word] == counts[word] + 1  # Bug 5
        else:
            counts[word] = 0  # Bug 6
    return counts


if __name__ == "__main__":
    numbers = [3, 1, 4, 1, 5, 9, 2, 6, 5, 3]

    print("=== 📊 Data Analysis ===")
    print(f"Numbers : {numbers}")
    print(f"Average : {calculate_average(numbers):.2f}  ← expected 3.90")
    print(f"Maximum : {find_max(numbers)}        ← expected 9")

    print("\n=== 🔤 Palindrome Tests ===")
    for word in ["racecar", "hello", "level", "python"]:
        result = is_palindrome(word)
        expected = word == word[::-1]
        mark = "✓" if result == expected else "✗"
        print(f"  {mark} '{word}' → {result}  (expected {expected})")

    print("\n=== 🔢 Fibonacci ===")
    fib = fibonacci(8)
    print(f"  First 8 terms : {fib}  ← expected 8 items, got {len(fib)}")

    print("\n=== 📖 Word Frequency ===")
    sample = "the quick brown fox jumps over the lazy dog the fox"
    wc = count_words(sample)
    print(f"  'the' appears {wc.get('the', 0)} time(s)  ← expected 3")
    print(f"  'fox' appears {wc.get('fox', 0)} time(s)  ← expected 2")
