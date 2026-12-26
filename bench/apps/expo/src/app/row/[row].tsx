import { Image } from 'expo-image';
import { Stack, useLocalSearchParams } from 'expo-router';
import { useState } from 'react';
import { Button, View } from 'react-native';
import Animated, { useAnimatedStyle, useSharedValue, withSpring } from 'react-native-reanimated';

import { pictures } from '../../pictures';

export default function Detail() {
  const row = Number(useLocalSearchParams<{ row: string }>().row);
  const [big, setBig] = useState(false);
  const side = useSharedValue(120);
  const style = useAnimatedStyle(() => ({ width: side.value, height: side.value }));
  return (
    <View style={{ flex: 1, alignItems: 'center', gap: 16, paddingTop: 16 }}>
      <Stack.Screen options={{ title: `Row ${row}` }} />
      <Animated.View style={style}>
        <Image source={pictures[row % 8]} style={{ flex: 1 }} />
      </Animated.View>
      <Button title="Grow" onPress={() => { side.value = withSpring(big ? 120 : 240); setBig(!big); }} />
    </View>
  );
}
