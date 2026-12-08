package main

type capacityGroups struct {
	Links   []int
	Buckets [][][]int
}

func groupWeights(input capacityGroups) [][][2]int {
	weights := make([][][2]int, len(input.Buckets))
	for bucket, groups := range input.Buckets {
		weights[bucket] = make([][2]int, len(groups))
		for index, group := range groups {
			links := 0
			for _, place := range group {
				links += input.Links[place]
			}
			weights[bucket][index] = [2]int{len(group), links}
		}
	}
	return weights
}

type schedule struct {
	Combinations [][]int
	Occupied     [][]int
	Windows      [][]int
	Allowed      []int
	Restricted   bool
	Limit        int
}

// Each result contains the index of the window and its first suitable
// combination. Combinations arrive in capacity and preference order.
func findAssignments(input schedule) [][2]int {
	available := make([][]int, 0, len(input.Combinations))
	indices := make([]int, 0, len(input.Combinations))
	allowed := make(map[int]bool, len(input.Allowed))
	for _, place := range input.Allowed {
		allowed[place] = true
	}
	for index, combination := range input.Combinations {
		if input.Restricted && !intersects(combination, allowed) {
			continue
		}
		available = append(available, combination)
		indices = append(indices, index)
	}

	assignments := make([][2]int, 0)
	occupied := make(map[int]bool)
	for index, window := range input.Windows {
		clear(occupied)
		for _, slot := range window {
			for _, place := range input.Occupied[slot] {
				occupied[place] = true
			}
		}
		for candidate, combination := range available {
			if !intersects(combination, occupied) {
				assignments = append(assignments, [2]int{index, indices[candidate]})
				break
			}
		}
		if input.Limit > 0 && len(assignments) >= input.Limit {
			break
		}
	}
	return assignments
}

func intersects(places []int, matching map[int]bool) bool {
	for _, place := range places {
		if matching[place] {
			return true
		}
	}
	return false
}
