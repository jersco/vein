package javax.inject

/** Google's transport library asks for this one interface of `javax.inject`, which Google's own repository does not have. */
interface Provider<T> { fun get(): T }
