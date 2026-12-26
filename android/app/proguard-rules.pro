# Room crea il database di WorkManager per reflection, dal costruttore senza
# argomenti di WorkDatabase_Impl. La sua regola (`-keep class * extends
# RoomDatabase`) tiene la classe ma non i costruttori, e R8 in full mode —
# il predefinito dell'AGP 9 — li toglie: l'app muore all'avvio del processo,
# prima ancora di Flutter.
-keep class * extends androidx.room.RoomDatabase {
    <init>();
}

# Stessa regola per WorkManager: ogni lavoro crea il suo InputMerger per
# reflection, e senza <init>() i worker falliscono prima di partire.
-keep class * extends androidx.work.InputMerger {
    <init>();
}
