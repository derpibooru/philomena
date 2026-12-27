import { makeLiteralMatcher } from '../literal';

describe('Literal field parsing', () => {
  it('should handle exact matching in arrayed fields', () => {
    const matcher = makeLiteralMatcher('safe', 0, false);
    expect(matcher('safe, solo', 'tags', 0)).toBe(true);
    expect(matcher('solo', 'tags', 0)).toBe(false);
  });

  it('should handle exact matching in non-arrayed fields', () => {
    const matcher = makeLiteralMatcher('safe', 0, false);
    expect(matcher('safe, solo', 'description', 0)).toBe(false);
    expect(matcher('safe', 'description', 0)).toBe(true);
    expect(matcher('solo', 'description', 0)).toBe(false);
  });

  it('should handle wildcard matching', () => {
    const matcher = makeLiteralMatcher('fl?tter*', 0, true);
    expect(matcher('fluttershy', 'tags', 0)).toBe(true);
    expect(matcher('flitter', 'tags', 0)).toBe(true);
    expect(matcher('rainbow dash', 'tags', 0)).toBe(false);
    expect(matcher('gentle flutter', 'tags', 0)).toBe(false);
  });

  describe('fuzzy matching', () => {
    it('should truncate fractional edit distances', () => {
      const matcher = makeLiteralMatcher('fluttersho', 0.8, false);
      expect(matcher('fluttersho', 'tags', 0)).toBe(true);
      expect(matcher('fluttershy', 'tags', 0)).toBe(false);
    });

    it('should handle integer edit distances and clamp to two', () => {
      const zeroMatcher = makeLiteralMatcher('fluttersho', 0, false);
      expect(zeroMatcher('fluttersho', 'tags', 0)).toBe(true);
      expect(zeroMatcher('fluttershy', 'tags', 0)).toBe(false);
      expect(zeroMatcher('rarity', 'tags', 0)).toBe(false);

      const oneMatcher = makeLiteralMatcher('fluttersho', 1, false);
      expect(oneMatcher('fluttersho', 'tags', 0)).toBe(true);
      expect(oneMatcher('fluttershy', 'tags', 0)).toBe(true);
      expect(oneMatcher('rarity', 'tags', 0)).toBe(false);

      const twoMatcher = makeLiteralMatcher('fluttershy', 2, false);
      expect(twoMatcher('flittersho', 'tags', 0)).toBe(true);
      expect(twoMatcher('clutterspy', 'tags', 0)).toBe(true);
      expect(twoMatcher('clutterspi', 'tags', 0)).toBe(false);

      const threeMatcher = makeLiteralMatcher('fluttershy', 3, false);
      expect(threeMatcher('flittersho', 'tags', 0)).toBe(true);
      expect(threeMatcher('flutter', 'tags', 0)).toBe(false);
    });

    it('should count only adjacent swaps as a single edit', () => {
      const matcher = makeLiteralMatcher('pony', 1, false);
      expect(matcher('pnoy', 'tags', 0)).toBe(true);
      expect(matcher('pyno', 'tags', 0)).toBe(false);
    });

    it('should operate on codepoints, not bytes', () => {
      expect(makeLiteralMatcher('🦊', 1, false)('🐴', 'tags', 0)).toBe(true);
      expect(makeLiteralMatcher('a🦊', 1, false)('a🐴', 'tags', 0)).toBe(true);
      expect(makeLiteralMatcher('a🦊', 1, false)('b🐴', 'tags', 0)).toBe(false);
      expect(makeLiteralMatcher('a🦊', 2, false)('🐴b', 'tags', 0)).toBe(true);
    });
  });
});
