#[vertex]
#version 450
// From SunshineClouds2 by David House (MIT License, see THIRD_PARTY.md).

#define MSAA_ENABLED 1

#include "./CloudsInc.comp"

#define STAGE_VERTEX
#include "./SunshineCloudsDisplay.rast"
#undef STAGE_VERTEX

#[fragment]
#version 450

#define MSAA_ENABLED 1

#include "./CloudsInc.comp"
#include "./SunshineCloudsDisplay.rast"
