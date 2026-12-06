import std/strformat
import logging

type
  Culture* = ref object # as -ref object- it only is referred from map dictionary
    index  : int # backreferrer
    parent : int # defaults to 0 (no parent), any other value means the object is child Culture

proc noCulture(): Culture =
    # culture at index [0] that is used if map/faction has no declared ones
    new(result)
    result.index = 0

proc newCulture(index: int): Culture =
    if index < 1:
        log |: fmt"Culture registering request of incorrect index: {index}. Returning empty culture instead" # ERROR type
        return noCulture()
    # if all items are correct, sets values below
    new(result)
    result.index  = index
    result.parent = 0

proc childCulture(parent: Culture, child_index: int): Culture =
    # creates subset of culture with inherited statistics unless overwritten
    if index < 1:
        log |: fmt"Culture registering request of incorrect index: {index}. Returning empty culture instead" # ERROR type
        return noCulture()
    # if all items are correct, sets values below
    new(result)
    result.index  = child_index
    result.parent = parent.index
