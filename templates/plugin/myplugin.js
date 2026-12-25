// The web side of `myplugin`: a function for each call, and under `views` one for each view, with the names that
// myplugin.blood declares.
export default {
    async greet({ name }) {
        // `throw new Failure('unavailable', 'why')`, imported from 'blood', for what this browser cannot do.
        return { greeted: `Hello ${name}, from your browser` }
    },

    views: {
        button({ say }) {
            const element = document.createElement('button')
            element.style.cssText = 'width:100%;height:100%;font:16px system-ui'
            element.onclick = () => say('pressed')
            return { element, update({ label }) { element.textContent = label } }
        },
    },
}
