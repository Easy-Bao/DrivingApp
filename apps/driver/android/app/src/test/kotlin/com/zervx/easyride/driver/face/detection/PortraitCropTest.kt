package com.zervx.easyride.driver.face.detection

import com.zervx.easyride.driver.face.model.FaceFrame
import org.junit.Assert.assertEquals
import org.junit.Test

class PortraitCropTest {
    @Test
    fun `keeps the face centered with room around it`() {
        val crop = portraitCrop(FaceFrame(520f, 760f, 920f, 1160f), 1440, 1920)

        assertEquals(CropArea(320, 460, 800, 1000), crop)
    }

    @Test
    fun `never reaches outside the photo`() {
        assertEquals(CropArea(0, 0, 800, 1000), portraitCrop(FaceFrame(0f, 20f, 400f, 420f), 1440, 1920))
        assertEquals(CropArea(0, 60, 1440, 1800), portraitCrop(FaceFrame(120f, 360f, 1320f, 1560f), 1440, 1920))
    }
}
