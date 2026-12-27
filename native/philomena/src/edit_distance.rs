pub fn within_osa_codepoint_distance(s1: String, s2: String, max_dist: usize) -> bool {
    let s1: Vec<char> = s1.chars().collect();
    let s2: Vec<char> = s2.chars().collect();

    // Recursion depth is bounded to the maximum distance even for long strings.
    within_osa_distance_recursive(&s1, &s2, max_dist, 0, 0)
}

fn within_osa_distance_recursive<T: PartialEq>(
    s1: &[T],
    s2: &[T],
    max_dist: usize,
    mut i: usize,
    mut j: usize,
) -> bool {
    if (s1.len() - i).abs_diff(s2.len() - j) > max_dist {
        return false;
    }

    while i < s1.len() && j < s2.len() && s1[i] == s2[j] {
        i += 1;
        j += 1;
    }

    if i == s1.len() || j == s2.len() {
        return true;
    }

    if max_dist == 0 {
        return false;
    }

    substitution(s1, s2, max_dist, i, j)
        || insertion(s1, s2, max_dist, i, j)
        || deletion(s1, s2, max_dist, i, j)
        || transposition(s1, s2, max_dist, i, j)
}

fn substitution<T: PartialEq>(s1: &[T], s2: &[T], max_dist: usize, i: usize, j: usize) -> bool {
    within_osa_distance_recursive(s1, s2, max_dist - 1, i + 1, j + 1)
}

fn deletion<T: PartialEq>(s1: &[T], s2: &[T], max_dist: usize, i: usize, j: usize) -> bool {
    within_osa_distance_recursive(s1, s2, max_dist - 1, i + 1, j)
}

fn insertion<T: PartialEq>(s1: &[T], s2: &[T], max_dist: usize, i: usize, j: usize) -> bool {
    within_osa_distance_recursive(s1, s2, max_dist - 1, i, j + 1)
}

fn transposition<T: PartialEq>(s1: &[T], s2: &[T], max_dist: usize, i: usize, j: usize) -> bool {
    s2.get(j + 1) == Some(&s1[i])
        && s1.get(i + 1) == Some(&s2[j])
        && within_osa_distance_recursive(s1, s2, max_dist - 1, i + 2, j + 2)
}
