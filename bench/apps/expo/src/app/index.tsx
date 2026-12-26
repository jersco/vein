// The bench app: 1,000 rows with a picture and two lines, a pushed page, a text field, one animation.
import { Image } from 'expo-image';
import { router, Stack } from 'expo-router';
import { FlatList, Pressable, StyleSheet, Text, TextInput, View } from 'react-native';

import { pictures } from '../pictures';

const rows = Array.from({ length: 1000 }, (_, i) => i);

export default function Home() {
  return (
    <View style={styles.page} onLayout={() => requestAnimationFrame(() => console.log("BENCH drawn"))}>
      <Stack.Screen options={{ title: 'Bench' }} />
      <TextInput style={styles.field} placeholder="Write here" />
      <FlatList
        data={rows}
        keyExtractor={(i) => String(i)}
        renderItem={({ item: i }) => (
          <Pressable style={styles.row} onPress={() => router.push(`/row/${i}`)}>
            <Image source={pictures[i % 8]} style={styles.picture} />
            <View>
              <Text style={styles.title}>Row {i}</Text>
              <Text style={styles.second}>Second line of row {i}</Text>
            </View>
          </Pressable>
        )}
      />
    </View>
  );
}

const styles = StyleSheet.create({
  page: { flex: 1 },
  field: { margin: 16, padding: 12, borderWidth: 1, borderColor: '#888', borderRadius: 8 },
  row: { flexDirection: 'row', alignItems: 'center', gap: 16, paddingHorizontal: 16, paddingVertical: 8 },
  picture: { width: 48, height: 48 },
  title: { fontSize: 16 },
  second: { fontSize: 14, color: '#666' },
});
