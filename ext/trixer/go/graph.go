package main

// Neighbours are stored in matrix column order so groups retain the order in
// which they were first discovered.
type graph [][]int

func adjacencyMatrix(links graph) [][]int {
	matrix := make([][]int, len(links))
	for row := range matrix {
		matrix[row] = make([]int, len(links))
	}
	for node, neighbours := range links {
		for _, neighbour := range neighbours {
			matrix[node][neighbour] = 1
			matrix[neighbour][node] = 1
		}
	}
	return matrix
}

func groupsOfTwo(neighbours graph) [][]int {
	pairs := make([][]int, 0)
	for node, links := range neighbours {
		for _, neighbour := range links {
			if neighbour > node && neighbour < len(neighbours) {
				pairs = append(pairs, []int{node, neighbour})
			}
		}
	}
	return pairs
}

type expansion struct {
	Neighbours graph
	Groups     [][]int
}

func expandGroups(input expansion) [][]int {
	groups := make([][]int, 0)
	if len(input.Groups) == 0 {
		return groups
	}
	seen := make(map[string]struct{})
	// A bitset identifies the members of each group independently of their
	// insertion order. Size it for the matrix and any extra columns.
	size := len(input.Neighbours)
	for _, row := range input.Neighbours {
		if len(row) > 0 && row[len(row)-1] >= size {
			size = row[len(row)-1] + 1
		}
	}
	members := make([]byte, (size+7)/8)

	for _, group := range input.Groups {
		clear(members)
		for _, node := range group {
			members[node/8] |= 1 << (node % 8)
		}
		for _, node := range group {
			for _, neighbour := range input.Neighbours[node] {
				mask := byte(1 << (neighbour % 8))
				if members[neighbour/8]&mask != 0 {
					continue
				}
				members[neighbour/8] |= mask
				key := string(members)
				if _, exists := seen[key]; !exists {
					seen[key] = struct{}{}
					extended := make([]int, len(group)+1)
					copy(extended, group)
					extended[len(group)] = neighbour
					groups = append(groups, extended)
				}
				members[neighbour/8] &^= mask
			}
		}
	}
	return groups
}

func connectedGroups(neighbours graph) [][][]int {
	groups := [][][]int{groupsOfTwo(neighbours)}
	for size := 3; size <= len(neighbours); size++ {
		groups = append(groups, expandGroups(expansion{neighbours, groups[len(groups)-1]}))
	}
	return groups
}
