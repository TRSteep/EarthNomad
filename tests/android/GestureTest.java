package org.earthnomad.gesturetest;

import android.app.Instrumentation;
import android.app.UiAutomation;
import android.os.Bundle;
import android.os.SystemClock;
import android.view.InputDevice;
import android.view.MotionEvent;

/** Sends an actual two-pointer stream through Android's input dispatcher. */
public final class GestureTest extends Instrumentation {
    @Override public void onCreate(Bundle arguments) { super.onCreate(arguments); start(); }
    @Override public void onStart() {
        Bundle result = new Bundle();
        try {
            UiAutomation automation = getUiAutomation();
            long down = SystemClock.uptimeMillis();
            send(automation, down, MotionEvent.ACTION_DOWN, 1, 440, 640);
            send(automation, down, MotionEvent.ACTION_POINTER_DOWN | (1 << 8), 2, 440, 640);
            for (int i = 1; i <= 20; i++) {
                send(automation, down, MotionEvent.ACTION_MOVE, 2, 440-i*9, 640+i*9);
                SystemClock.sleep(20);
            }
            send(automation, down, MotionEvent.ACTION_POINTER_UP | (1 << 8), 2, 260, 820);
            send(automation, down, MotionEvent.ACTION_UP, 1, 260, 820);
            result.putString("stream", "PASS: 2-pointer spread injected through Android input dispatcher");
            finish(-1, result);
        } catch (Throwable error) {
            result.putString("error", error.toString());
            finish(0, result);
        }
    }
    private void send(UiAutomation automation, long down, int action, int count, float x0, float x1) {
        MotionEvent.PointerProperties[] properties = new MotionEvent.PointerProperties[count];
        MotionEvent.PointerCoords[] coordinates = new MotionEvent.PointerCoords[count];
        for (int i=0; i<count; i++) {
            properties[i] = new MotionEvent.PointerProperties();
            properties[i].id=i;
            properties[i].toolType=MotionEvent.TOOL_TYPE_FINGER;
            coordinates[i]=new MotionEvent.PointerCoords();
            coordinates[i].x=i==0?x0:x1;
            coordinates[i].y=1200;
            coordinates[i].pressure=1;
            coordinates[i].size=0.1f;
        }
        MotionEvent event=MotionEvent.obtain(down,SystemClock.uptimeMillis(),action,count,properties,coordinates,0,0,1,1,0,0,InputDevice.SOURCE_TOUCHSCREEN,0);
        try {
            if (!automation.injectInputEvent(event,true)) throw new AssertionError("Input injection rejected");
        } finally { event.recycle(); }
    }
}
