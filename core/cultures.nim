import std/strformat
import std/strutils
import logging
import common

type
  Culture* = ref object # as -ref object- it only is referred from map dictionary
    index*    : string # backreferrer
    parent*   : string # defaults to "" (no parent), any other value means the object is child Culture
    showable* : bool   # whether it is shown as faction's culture if it's child (first 'true' child is displayed)
    name*     : string
    av_loc*   : seq[int]
    av_bld*   : seq[int]
    av_ent*   : seq[int]

proc `$`* (c: Culture): string =
    result = fmt"Culture of index: {c.index} [{c.name}] | Has parent? {not isEmptyOrWhitespace(c.parent)} ({c.parent})"

proc noCulture* (): Culture =
    # culture at index [_] that is used if map/faction has no declared ones
    new(result)
    result.index  = DEF_CULT_ID
    result.parent = ""
    result.name   = ""

proc newCulture* (index, name: string, av_l, av_b, av_e: seq[int] = @[]): Culture =
    if isEmptyOrWhitespace(index):
        log |: fmt"Culture registering request of incorrect index: {index}. Returning empty culture instead"[ERROR]
        return noCulture()
    # if all items are correct, sets values below
    new(result)
    result.index    = index
    result.parent   = ""
    result.showable = true
    result.name     = name
    result.av_loc   = av_l
    result.av_bld   = av_b
    result.av_ent   = av_e

proc childCulture* (parent: Culture, child_index, name: string, av_l, av_b, av_e: seq[int] = @[], showable: bool = true): Culture =
    # creates subset of culture with inherited statistics unless overwritten
    if isEmptyOrWhitespace(child_index):
        log |: fmt"Culture registering request of incorrect index: {child_index}. Returning empty culture instead"[ERROR]
        return noCulture()
    # if all items are correct, sets values below
    new(result)
    result.index    = child_index
    result.parent   = parent.index
    result.showable = showable
    result.name     = name
    result.av_loc   = av_l
    result.av_bld   = av_b
    result.av_ent   = av_e