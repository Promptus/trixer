package main

import "C"

import "encoding/json"

//export TrixerCall
func TrixerCall(operation, payload *C.char) (response *C.char) {
	// Report invalid native indices to Ruby instead of terminating its process.
	defer func() {
		if recover() != nil {
			response = nil
		}
	}()

	input := []byte(C.GoString(payload))
	var result any
	var err error

	switch C.GoString(operation) {
	case "matrix":
		result, err = run(input, adjacencyMatrix)
	case "pairs":
		result, err = run(input, groupsOfTwo)
	case "expand":
		result, err = run(input, expandGroups)
	case "groups":
		result, err = run(input, connectedGroups)
	case "group_weights":
		result, err = run(input, groupWeights)
	case "assign":
		result, err = run(input, findAssignments)
	default:
		return nil
	}

	if err != nil {
		return nil
	}
	output, err := json.Marshal(result)
	if err != nil {
		return nil
	}
	return C.CString(string(output))
}

func run[Input, Output any](data []byte, operation func(Input) Output) (Output, error) {
	var input Input
	if err := json.Unmarshal(data, &input); err != nil {
		var output Output
		return output, err
	}
	return operation(input), nil
}

func main() {}
