#[vertex]
#version 450
// From SunshineClouds2 by David House (MIT License, see THIRD_PARTY.md).

#include "./CloudsInc.comp"

#define STAGE_VERTEX
#include "./SunshineCloudsDisplay.rast"
#undef STAGE_VERTEX

#[fragment]
#version 450

#include "./CloudsInc.comp"
#include "./SunshineCloudsDisplay.rast"
