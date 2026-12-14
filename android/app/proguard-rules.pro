# Room builds this implementation by name and calls its no-arg constructor
# from WorkManagerInitializer, before Flutter can display the first frame.
-keep class androidx.work.impl.WorkDatabase_Impl {
    <init>();
}

# WorkManager reconstructs persisted sync jobs through WorkerFactory.
-keep class app.svoido.android.SyncWorker {
    <init>(android.content.Context, androidx.work.WorkerParameters);
}
