import { FieldMatcher } from './types';

function extractValues(v: string, name: string) {
  return name === 'tags' ? v.split(', ') : [v];
}

function makeExactMatcher(term: string): FieldMatcher {
  return (v, name) => {
    const values = extractValues(v, name);

    for (const val of values) {
      if (val.toLowerCase() === term.toLowerCase()) {
        return true;
      }
    }

    return false;
  };
}

function makeWildcardMatcher(term: string): FieldMatcher {
  // Transforms wildcard match into regular expression.
  // A custom NFA with caching may be more sophisticated but not
  // likely to be faster.

  const regexpForm = term
    .replace(/([.+^$[\]\\(){}|-])/g, '\\$1')
    .replace(/([^\\]|[^\\](?:\\\\)+)\*/g, '$1.*')
    .replace(/^(?:\\\\)*\*/g, '.*')
    .replace(/([^\\]|[^\\](?:\\\\)+)\?/g, '$1.?')
    .replace(/^(?:\\\\)*\?/g, '.?');

  const wildcard = new RegExp(`^${regexpForm}$`, 'i');

  return (v, name) => {
    const values = extractValues(v, name);

    for (const val of values) {
      if (wildcard.test(val)) {
        return true;
      }
    }

    return false;
  };
}

function withinOsaCodepointDistance(
  s1: string[],
  s2: string[],
  maxDist: number,
  leftStart: number,
  rightStart: number,
): boolean {
  let i = leftStart;
  let j = rightStart;

  if (Math.abs(s1.length - i - (s2.length - j)) > maxDist) {
    return false;
  }

  while (i < s1.length && j < s2.length && s1[i] === s2[j]) {
    i++;
    j++;
  }

  if (i === s1.length || j === s2.length) {
    return true;
  }

  if (maxDist === 0) {
    return false;
  }

  // Recursion depth is bounded to the maximum distance even for long strings.
  return (
    /* substitution */ withinOsaCodepointDistance(s1, s2, maxDist - 1, i + 1, j + 1) ||
    /* insertion */ withinOsaCodepointDistance(s1, s2, maxDist - 1, i + 1, j) ||
    /* deletion */ withinOsaCodepointDistance(s1, s2, maxDist - 1, i, j + 1) ||
    /* transposition */ (s2[j + 1] === s1[i] &&
      s1[i + 1] === s2[j] &&
      withinOsaCodepointDistance(s1, s2, maxDist - 1, i + 2, j + 2))
  );
}

function fuzzyMatch(term: string, targetStr: string, fuzz: number): boolean {
  const termCodepoints = Array.from(term.toLowerCase());
  const targetStrCodepoints = Array.from(targetStr.toLowerCase());
  const targetDistance = Math.min(Math.trunc(fuzz), 2);

  return withinOsaCodepointDistance(termCodepoints, targetStrCodepoints, targetDistance, 0, 0);
}

function makeFuzzyMatcher(term: string, fuzz: number): FieldMatcher {
  return (v, name) => {
    const values = extractValues(v, name);

    for (const val of values) {
      if (fuzzyMatch(term, val, fuzz)) {
        return true;
      }
    }

    return false;
  };
}

export function makeLiteralMatcher(term: string, fuzz: number, wildcardable: boolean): FieldMatcher {
  if (fuzz === 0 && !wildcardable) {
    return makeExactMatcher(term);
  }

  if (!wildcardable) {
    return makeFuzzyMatcher(term, fuzz);
  }

  return makeWildcardMatcher(term);
}
