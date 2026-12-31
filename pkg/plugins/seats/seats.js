// A page has no seats: whoever looks at it beside its person opens it in a tab of their own.
export default {
    watch(_, answers) { answers.send({ all: { seats: [] } }) },
}
