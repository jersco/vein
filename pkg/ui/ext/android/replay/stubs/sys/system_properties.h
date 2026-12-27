// In place of Android's, for a test on a machine that is no phone.
#pragma once
#define PROP_VALUE_MAX 92
extern "C" int __system_property_get(const char *name, char *value);
