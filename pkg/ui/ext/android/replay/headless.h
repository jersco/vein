// The OpenGL ES backend on a Linux machine with no screen: Mesa, which draws with the processor.
#pragma once
#include "gl.h"
#include <memory>

std::unique_ptr<Gpu> headlessGl();
