export default {
    about() {
        const link = navigator.connection
        return { about: { generation: link?.type === 'cellular' ? (link.effectiveType ?? '').replace('slow-', '').toUpperCase() : '', carrier: '' } }
    },
}
