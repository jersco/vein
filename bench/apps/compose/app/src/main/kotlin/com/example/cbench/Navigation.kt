// The bench app: 1,000 rows with a picture and two lines, a pushed page, a text field, one animation.
package com.example.cbench

import android.graphics.BitmapFactory
import androidx.activity.compose.ReportDrawn
import androidx.compose.animation.core.animateDpAsState
import androidx.compose.foundation.Image
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import androidx.navigation3.runtime.NavKey
import androidx.navigation3.runtime.entryProvider
import androidx.navigation3.runtime.rememberNavBackStack
import androidx.navigation3.ui.NavDisplay
import kotlinx.serialization.Serializable

@Serializable data class Row(val index: Int) : NavKey

@Composable
fun MainNavigation() {
  val backStack = rememberNavBackStack(Main)

  NavDisplay(
    backStack = backStack,
    onBack = { backStack.removeLastOrNull() },
    entryProvider =
      entryProvider {
        entry<Main> { HomeScreen(onRow = { backStack.add(Row(it)) }) }
        entry<Row> { DetailScreen(it.index) }
      },
  )
}

@Composable
fun pictures(): List<androidx.compose.ui.graphics.ImageBitmap> {
  val context = LocalContext.current
  return remember { List(8) { context.assets.open("p$it.png").use { s -> BitmapFactory.decodeStream(s).asImageBitmap() } } }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun HomeScreen(onRow: (Int) -> Unit) {
  var draft by remember { mutableStateOf("") }
  val pictures = pictures()
  Scaffold(topBar = { TopAppBar(title = { Text("Bench") }) }) { padding ->
    ReportDrawn() // Measurement: logs "Fully drawn" once the list is on screen.
    Column(Modifier.padding(padding)) {
      TextField(draft, { draft = it }, placeholder = { Text("Write here") }, modifier = Modifier.fillMaxWidth().padding(16.dp))
      LazyColumn {
        items(1000) { i ->
          ListItem(
            headlineContent = { Text("Row $i") },
            supportingContent = { Text("Second line of row $i") },
            leadingContent = { Image(pictures[i % 8], null, Modifier.size(48.dp)) },
            modifier = Modifier.clickable { onRow(i) },
          )
        }
      }
    }
  }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun DetailScreen(row: Int) {
  var big by remember { mutableStateOf(false) }
  val side by animateDpAsState(if (big) 240.dp else 120.dp)
  val pictures = pictures()
  Scaffold(topBar = { TopAppBar(title = { Text("Row $row") }) }) { padding ->
    Column(Modifier.padding(padding).fillMaxSize(), horizontalAlignment = Alignment.CenterHorizontally) {
      Image(pictures[row % 8], null, Modifier.size(side))
      Button(onClick = { big = !big }) { Text("Grow") }
    }
  }
}
